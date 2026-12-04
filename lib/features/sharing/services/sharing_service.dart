import 'dart:math';

import '../../../core/database/database_helper.dart';
import '../../../core/database/database_tables.dart';

class SharingSessionModel {
  final int id;
  final int patientId;
  final String accessCode;
  final int? doctorId;
  final DateTime expiresAt;
  final bool isRevoked;
  final DateTime createdAt;
  final int recordCount;

  SharingSessionModel({
    required this.id,
    required this.patientId,
    required this.accessCode,
    this.doctorId,
    required this.expiresAt,
    required this.isRevoked,
    required this.createdAt,
    required this.recordCount,
  });

  bool get isActive => !isRevoked && expiresAt.isAfter(DateTime.now());

  Duration get remainingTime {
    final diff = expiresAt.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }
}

class SharingService {
  final DatabaseHelper _dbHelper;

  SharingService({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  /// Generates a random 6-character alphanumeric sharing code (e.g. MED-8942).
  String _generateAccessCode() {
    final random = Random();
    const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final code = List.generate(4, (index) => letters[random.nextInt(letters.length)]).join();
    return 'MED-$code';
  }

  /// Creates a new sharing session for the given [recordIds] and [duration].
  Future<SharingSessionModel> createSharingSession({
    required int patientId,
    required List<int> recordIds,
    required Duration duration,
    int? doctorId,
  }) async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final expiresAt = now.add(duration);
    final accessCode = _generateAccessCode();

    final nowIso = now.toIso8601String();
    final expiresIso = expiresAt.toIso8601String();

    final sessionId = await db.insert(
      DatabaseTables.tableSharingSessions,
      {
        DatabaseTables.colSessionPatientId: patientId,
        DatabaseTables.colSessionAccessCode: accessCode,
        DatabaseTables.colSessionDoctorId: doctorId,
        DatabaseTables.colSessionExpiresAt: expiresIso,
        DatabaseTables.colSessionIsRevoked: 0,
        DatabaseTables.colSessionCreatedAt: nowIso,
      },
    );

    for (final recordId in recordIds) {
      await db.insert(
        DatabaseTables.tableSharedRecords,
        {
          DatabaseTables.colSharedSessionId: sessionId,
          DatabaseTables.colSharedRecordId: recordId,
        },
      );
    }

    return SharingSessionModel(
      id: sessionId,
      patientId: patientId,
      accessCode: accessCode,
      doctorId: doctorId,
      expiresAt: expiresAt,
      isRevoked: false,
      createdAt: now,
      recordCount: recordIds.length,
    );
  }

  /// Gets all active and expired sharing sessions created by a patient.
  Future<List<SharingSessionModel>> getPatientSharingSessions(int patientId) async {
    final db = await _dbHelper.database;

    final rows = await db.rawQuery('''
      SELECT ss.*, COUNT(sr.record_id) as record_count
      FROM ${DatabaseTables.tableSharingSessions} ss
      LEFT JOIN ${DatabaseTables.tableSharedRecords} sr ON ss.${DatabaseTables.colSessionId} = sr.${DatabaseTables.colSharedSessionId}
      WHERE ss.${DatabaseTables.colSessionPatientId} = ?
      GROUP BY ss.${DatabaseTables.colSessionId}
      ORDER BY ss.${DatabaseTables.colSessionCreatedAt} DESC
    ''', [patientId]);

    return rows.map((row) {
      return SharingSessionModel(
        id: row[DatabaseTables.colSessionId] as int,
        patientId: row[DatabaseTables.colSessionPatientId] as int,
        accessCode: row[DatabaseTables.colSessionAccessCode] as String,
        doctorId: row[DatabaseTables.colSessionDoctorId] as int?,
        expiresAt: DateTime.parse(row[DatabaseTables.colSessionExpiresAt] as String),
        isRevoked: (row[DatabaseTables.colSessionIsRevoked] as int) == 1,
        createdAt: DateTime.parse(row[DatabaseTables.colSessionCreatedAt] as String),
        recordCount: (row['record_count'] as int?) ?? 0,
      );
    }).toList();
  }

  /// Revokes an active sharing session immediately.
  Future<bool> revokeSharingSession(int sessionId) async {
    final db = await _dbHelper.database;
    final updated = await db.update(
      DatabaseTables.tableSharingSessions,
      {DatabaseTables.colSessionIsRevoked: 1},
      where: '${DatabaseTables.colSessionId} = ?',
      whereArgs: [sessionId],
    );
    return updated > 0;
  }
}
