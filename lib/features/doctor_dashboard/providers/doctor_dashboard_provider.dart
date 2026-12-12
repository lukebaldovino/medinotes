import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../../core/database/database_helper.dart';
import '../../../core/database/database_tables.dart';
import '../../../core/storage/file_storage_service.dart';
import '../../../models/medical_record.dart';
import '../../../models/patient.dart';

class SharedSessionSummary {
  final int sessionId;
  final String accessCode;
  final Patient patient;
  final DateTime expiresAt;
  final bool isRevoked;
  final List<MedicalRecord> records;

  SharedSessionSummary({
    required this.sessionId,
    required this.accessCode,
    required this.patient,
    required this.expiresAt,
    required this.isRevoked,
    required this.records,
  });

  bool get isActive => !isRevoked && expiresAt.isAfter(DateTime.now());

  Duration get remainingTime {
    final diff = expiresAt.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }
}

class DoctorDashboardProvider with ChangeNotifier {
  final DatabaseHelper _dbHelper;
  final FileStorageService _fileStorage;

  List<SharedSessionSummary> _activeSessions = [];
  bool _isLoading = false;
  String? _errorMessage;
  int? _currentDoctorId;
  String? _currentDoctorName;
  String? _currentDoctorImagePath;
  bool _isSavingPhoto = false;
  String? _photoErrorMessage;

  DoctorDashboardProvider({DatabaseHelper? dbHelper, FileStorageService? fileStorage})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance,
        _fileStorage = fileStorage ?? FileStorageService.instance;

  List<SharedSessionSummary> get activeSessions => _activeSessions;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int? get currentDoctorId => _currentDoctorId;
  String? get currentDoctorName => _currentDoctorName;
  String? get currentDoctorImagePath => _currentDoctorImagePath;
  bool get isSavingPhoto => _isSavingPhoto;
  String? get photoErrorMessage => _photoErrorMessage;

  /// Resolves the `doctors.id` and `doctors.full_name` linked to [userId].
  Future<int?> resolveDoctorForUser(String? userId) async {
    final parsedUserId = userId != null ? int.tryParse(userId) : null;
    if (parsedUserId == null) return _currentDoctorId;

    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseTables.tableDoctors,
      columns: [
        DatabaseTables.colDoctorId,
        DatabaseTables.colDoctorFullName,
        DatabaseTables.colDoctorImagePath,
      ],
      where: '${DatabaseTables.colDoctorUserId} = ?',
      whereArgs: [parsedUserId],
      limit: 1,
    );

    if (rows.isNotEmpty) {
      _currentDoctorId = rows.first[DatabaseTables.colDoctorId] as int?;
      _currentDoctorName = rows.first[DatabaseTables.colDoctorFullName] as String?;
      _currentDoctorImagePath = rows.first[DatabaseTables.colDoctorImagePath] as String?;
    }
    return _currentDoctorId;
  }

  /// Sets the signed-in doctor's profile picture, or removes it when [newPhoto] is null.
  /// The old file is deleted only after the database update succeeds.
  Future<bool> updateProfilePhoto({File? newPhoto}) async {
    final doctorId = _currentDoctorId;
    if (doctorId == null) {
      _photoErrorMessage = 'No doctor profile is linked to this account.';
      notifyListeners();
      return false;
    }

    _isSavingPhoto = true;
    _photoErrorMessage = null;
    notifyListeners();

    final previousPath = _currentDoctorImagePath;
    String? savedPath;

    try {
      if (newPhoto != null) {
        savedPath = await _fileStorage.saveProfileImage(sourceFile: newPhoto);
      }

      final db = await _dbHelper.database;
      await db.update(
        DatabaseTables.tableDoctors,
        {DatabaseTables.colDoctorImagePath: savedPath},
        where: '${DatabaseTables.colDoctorId} = ?',
        whereArgs: [doctorId],
      );

      _currentDoctorImagePath = savedPath;
      if (previousPath != null && previousPath != savedPath) {
        await _fileStorage.deleteFile(previousPath);
      }
      return true;
    } catch (e) {
      if (savedPath != null) {
        await _fileStorage.deleteFile(savedPath);
      }
      _photoErrorMessage = 'Failed to update profile photo: $e';
      return false;
    } finally {
      _isSavingPhoto = false;
      notifyListeners();
    }
  }

  Future<void> loadSharedRecordsForUser(String? userId) async {
    final doctorId = await resolveDoctorForUser(userId);
    if (doctorId == null) {
      _activeSessions = [];
      _errorMessage = 'No doctor profile is linked to this account.';
      notifyListeners();
      return;
    }
    await loadSharedRecordsForDoctor(doctorId);
  }

  Future<void> loadSharedRecordsForDoctor(int doctorId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final db = await _dbHelper.database;
      final nowIso = DateTime.now().toIso8601String();

      // Alias sharing_sessions columns explicitly so p.id / p.created_at do not
      // overwrite ss.id / ss.created_at in the joined row map.
      final sessionRows = await db.rawQuery('''
        SELECT
          p.*,
          ss.${DatabaseTables.colSessionId} AS session_id,
          ss.${DatabaseTables.colSessionAccessCode} AS session_access_code,
          ss.${DatabaseTables.colSessionExpiresAt} AS session_expires_at,
          ss.${DatabaseTables.colSessionIsRevoked} AS session_is_revoked
        FROM ${DatabaseTables.tableSharingSessions} ss
        JOIN ${DatabaseTables.tablePatients} p ON ss.${DatabaseTables.colSessionPatientId} = p.${DatabaseTables.colPatientId}
        WHERE (ss.${DatabaseTables.colSessionDoctorId} = ? OR ss.${DatabaseTables.colSessionDoctorId} IS NULL)
          AND ss.${DatabaseTables.colSessionIsRevoked} = 0
          AND ss.${DatabaseTables.colSessionExpiresAt} > ?
        ORDER BY ss.${DatabaseTables.colSessionCreatedAt} DESC
      ''', [doctorId, nowIso]);

      final List<SharedSessionSummary> summaries = [];

      for (final row in sessionRows) {
        final sessionId = row['session_id'] as int;
        final accessCode = row['session_access_code'] as String;
        final expiresAt = DateTime.parse(row['session_expires_at'] as String);
        final isRevoked = (row['session_is_revoked'] as int) == 1;

        final patient = Patient.fromMap(row);

        // Fetch medical records for this sharing session
        final recordRows = await db.rawQuery('''
          SELECT r.*, c.name AS category_name, c.icon AS category_icon
          FROM ${DatabaseTables.tableMedicalRecords} r
          JOIN ${DatabaseTables.tableRecordCategories} c ON r.${DatabaseTables.colRecordCategoryId} = c.${DatabaseTables.colCategoryId}
          JOIN ${DatabaseTables.tableSharedRecords} sr ON r.${DatabaseTables.colRecordId} = sr.${DatabaseTables.colSharedRecordId}
          WHERE sr.${DatabaseTables.colSharedSessionId} = ?
          ORDER BY r.${DatabaseTables.colRecordDate} DESC
        ''', [sessionId]);

        final records = recordRows.map((map) => MedicalRecord.fromMap(map)).toList();

        summaries.add(
          SharedSessionSummary(
            sessionId: sessionId,
            accessCode: accessCode,
            patient: patient,
            expiresAt: expiresAt,
            isRevoked: isRevoked,
            records: records,
          ),
        );
      }

      _activeSessions = summaries;
    } catch (e) {
      _errorMessage = 'Failed to load shared patient records: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Binds an access code to doctorId if valid and active.
  Future<bool> claimAccessCode({
    required String code,
    required int doctorId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final cleanCode = code.trim().toUpperCase();
      final db = await _dbHelper.database;
      final nowIso = DateTime.now().toIso8601String();

      final results = await db.query(
        DatabaseTables.tableSharingSessions,
        where: '${DatabaseTables.colSessionAccessCode} = ? AND ${DatabaseTables.colSessionIsRevoked} = 0 AND ${DatabaseTables.colSessionExpiresAt} > ?',
        whereArgs: [cleanCode, nowIso],
      );

      if (results.isEmpty) {
        _errorMessage = 'Invalid, expired, or revoked access code.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final sessionId = results.first[DatabaseTables.colSessionId] as int;

      // Bind session to this doctor
      await db.update(
        DatabaseTables.tableSharingSessions,
        {DatabaseTables.colSessionDoctorId: doctorId},
        where: '${DatabaseTables.colSessionId} = ?',
        whereArgs: [sessionId],
      );

      await loadSharedRecordsForDoctor(doctorId);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to claim access code: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
