import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../constants/app_constants.dart';
import '../security/password_hasher.dart';
import 'database_migrations.dart';
import 'database_tables.dart';

class DatabaseHelper {
  static const String _databaseName = 'medinotes.db';

  /// Schema version this build reads and writes.
  static const int _databaseVersion = DatabaseMigrations.latestVersion;

  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _database;
  static Future<Database>? _opening;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null) return existing;

    return _opening ??= _initDatabase().then(
      (db) async {
        // Ensure demo accounts and profiles exist on every database access
        await _ensureDemoAccounts(db);
        _database = db;
        return db;
      },
    ).whenComplete(() => _opening = null);
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _databaseName);

    return await openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON;');
  }

  Future<void> _onCreate(Database db, int version) async {
    // 1. Users Table
    await db.execute('''
      CREATE TABLE ${DatabaseTables.tableUsers} (
        ${DatabaseTables.colUserId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DatabaseTables.colUserEmail} TEXT NOT NULL UNIQUE,
        ${DatabaseTables.colUserPasswordHash} TEXT NOT NULL,
        ${DatabaseTables.colUserPasswordSalt} TEXT NOT NULL,
        ${DatabaseTables.colUserRole} TEXT NOT NULL,
        ${DatabaseTables.colUserCreatedAt} TEXT NOT NULL
      );
    ''');

    // 2. Patients Table
    await db.execute('''
      CREATE TABLE ${DatabaseTables.tablePatients} (
        ${DatabaseTables.colPatientId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DatabaseTables.colPatientUserId} INTEGER UNIQUE,
        ${DatabaseTables.colPatientFullName} TEXT NOT NULL,
        ${DatabaseTables.colPatientBirthDate} TEXT NOT NULL,
        ${DatabaseTables.colPatientSex} TEXT NOT NULL,
        ${DatabaseTables.colPatientBloodType} TEXT,
        ${DatabaseTables.colPatientContactNumber} TEXT,
        ${DatabaseTables.colPatientEmergencyContact} TEXT,
        ${DatabaseTables.colPatientAllergies} TEXT,
        ${DatabaseTables.colPatientProfileImagePath} TEXT,
        ${DatabaseTables.colPatientCreatedAt} TEXT NOT NULL,
        ${DatabaseTables.colPatientUpdatedAt} TEXT NOT NULL,
        FOREIGN KEY (${DatabaseTables.colPatientUserId}) 
          REFERENCES ${DatabaseTables.tableUsers} (${DatabaseTables.colUserId}) ON DELETE CASCADE
      );
    ''');

    // 3. Record Categories Table
    await db.execute('''
      CREATE TABLE ${DatabaseTables.tableRecordCategories} (
        ${DatabaseTables.colCategoryId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DatabaseTables.colCategoryName} TEXT NOT NULL UNIQUE,
        ${DatabaseTables.colCategoryIcon} TEXT NOT NULL
      );
    ''');

    // 4. Medical Records Table
    await db.execute('''
      CREATE TABLE ${DatabaseTables.tableMedicalRecords} (
        ${DatabaseTables.colRecordId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DatabaseTables.colRecordTitle} TEXT NOT NULL,
        ${DatabaseTables.colRecordCategoryId} INTEGER NOT NULL,
        ${DatabaseTables.colRecordDescription} TEXT,
        ${DatabaseTables.colRecordDate} TEXT NOT NULL,
        ${DatabaseTables.colRecordDoctorName} TEXT,
        ${DatabaseTables.colRecordFacilityName} TEXT,
        ${DatabaseTables.colRecordFilePath} TEXT,
        ${DatabaseTables.colRecordFileType} TEXT,
        ${DatabaseTables.colRecordCreatedAt} TEXT NOT NULL,
        ${DatabaseTables.colRecordUpdatedAt} TEXT NOT NULL,
        FOREIGN KEY (${DatabaseTables.colRecordCategoryId}) 
          REFERENCES ${DatabaseTables.tableRecordCategories} (${DatabaseTables.colCategoryId}) 
          ON DELETE RESTRICT
      );
    ''');

    // 5. Doctors Table
    await db.execute('''
      CREATE TABLE ${DatabaseTables.tableDoctors} (
        ${DatabaseTables.colDoctorId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DatabaseTables.colDoctorUserId} INTEGER UNIQUE,
        ${DatabaseTables.colDoctorFullName} TEXT NOT NULL,
        ${DatabaseTables.colDoctorSpecialty} TEXT NOT NULL,
        ${DatabaseTables.colDoctorClinicName} TEXT NOT NULL,
        ${DatabaseTables.colDoctorAddress} TEXT NOT NULL,
        ${DatabaseTables.colDoctorContactNumber} TEXT NOT NULL,
        ${DatabaseTables.colDoctorDescription} TEXT,
        ${DatabaseTables.colDoctorImagePath} TEXT,
        ${DatabaseTables.colDoctorIsFavorite} INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (${DatabaseTables.colDoctorUserId}) 
          REFERENCES ${DatabaseTables.tableUsers} (${DatabaseTables.colUserId}) ON DELETE SET NULL
      );
    ''');

    // 6. Visits Table
    await db.execute('''
      CREATE TABLE ${DatabaseTables.tableVisits} (
        ${DatabaseTables.colVisitId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DatabaseTables.colVisitDoctorId} INTEGER,
        ${DatabaseTables.colVisitDate} TEXT NOT NULL,
        ${DatabaseTables.colVisitReason} TEXT NOT NULL,
        ${DatabaseTables.colVisitDiagnosis} TEXT,
        ${DatabaseTables.colVisitNotes} TEXT,
        ${DatabaseTables.colVisitCreatedAt} TEXT NOT NULL,
        FOREIGN KEY (${DatabaseTables.colVisitDoctorId}) 
          REFERENCES ${DatabaseTables.tableDoctors} (${DatabaseTables.colDoctorId}) 
          ON DELETE SET NULL
      );
    ''');

    // 7. Sharing Sessions Table
    await db.execute('''
      CREATE TABLE ${DatabaseTables.tableSharingSessions} (
        ${DatabaseTables.colSessionId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DatabaseTables.colSessionPatientId} INTEGER NOT NULL,
        ${DatabaseTables.colSessionAccessCode} TEXT NOT NULL UNIQUE,
        ${DatabaseTables.colSessionDoctorId} INTEGER,
        ${DatabaseTables.colSessionExpiresAt} TEXT NOT NULL,
        ${DatabaseTables.colSessionIsRevoked} INTEGER NOT NULL DEFAULT 0,
        ${DatabaseTables.colSessionCreatedAt} TEXT NOT NULL,
        FOREIGN KEY (${DatabaseTables.colSessionPatientId}) 
          REFERENCES ${DatabaseTables.tablePatients} (${DatabaseTables.colPatientId}) ON DELETE CASCADE,
        FOREIGN KEY (${DatabaseTables.colSessionDoctorId}) 
          REFERENCES ${DatabaseTables.tableDoctors} (${DatabaseTables.colDoctorId}) ON DELETE SET NULL
      );
    ''');

    // 8. Shared Records Junction Table
    await db.execute('''
      CREATE TABLE ${DatabaseTables.tableSharedRecords} (
        ${DatabaseTables.colSharedSessionId} INTEGER NOT NULL,
        ${DatabaseTables.colSharedRecordId} INTEGER NOT NULL,
        PRIMARY KEY (${DatabaseTables.colSharedSessionId}, ${DatabaseTables.colSharedRecordId}),
        FOREIGN KEY (${DatabaseTables.colSharedSessionId}) 
          REFERENCES ${DatabaseTables.tableSharingSessions} (${DatabaseTables.colSessionId}) ON DELETE CASCADE,
        FOREIGN KEY (${DatabaseTables.colSharedRecordId}) 
          REFERENCES ${DatabaseTables.tableMedicalRecords} (${DatabaseTables.colRecordId}) ON DELETE CASCADE
      );
    ''');

    // Performance Indexes
    await db.execute('''
      CREATE INDEX idx_medical_records_date 
      ON ${DatabaseTables.tableMedicalRecords} (${DatabaseTables.colRecordDate} DESC);
    ''');
    await db.execute('''
      CREATE INDEX idx_doctors_specialty 
      ON ${DatabaseTables.tableDoctors} (${DatabaseTables.colDoctorSpecialty});
    ''');
    await db.execute('''
      CREATE INDEX idx_sharing_sessions_code 
      ON ${DatabaseTables.tableSharingSessions} (${DatabaseTables.colSessionAccessCode});
    ''');

    // Seed Initial Data
    await _seedDatabase(db);
  }

  Future<void> _seedDatabase(Database db) async {
    // 1. Seed Categories
    for (final cat in AppConstants.defaultCategories) {
      await db.insert(
        DatabaseTables.tableRecordCategories,
        {
          DatabaseTables.colCategoryId: cat['id'],
          DatabaseTables.colCategoryName: cat['name'],
          DatabaseTables.colCategoryIcon: cat['icon'],
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    // 2. Seed Sample Doctors (directory)
    final sampleDoctors = [
      {
        DatabaseTables.colDoctorFullName: 'Dr. Arthur Pendelton, MD, FACC',
        DatabaseTables.colDoctorSpecialty: 'Cardiology',
        DatabaseTables.colDoctorClinicName: 'Heart & Vascular Care Center',
        DatabaseTables.colDoctorAddress: 'Room 512, Heart Institute, 45 Healthcare Ave',
        DatabaseTables.colDoctorContactNumber: '+63 918 234 5678',
        DatabaseTables.colDoctorDescription:
            'Interventional cardiologist specializing in hypertension, coronary artery disease, and lipid management.',
        DatabaseTables.colDoctorIsFavorite: 1,
      },
      {
        DatabaseTables.colDoctorFullName: 'Dr. Elena Reyes, MD, FPPS',
        DatabaseTables.colDoctorSpecialty: 'Pediatrics',
        DatabaseTables.colDoctorClinicName: 'Children Wellness & Vaccine Hub',
        DatabaseTables.colDoctorAddress: '2nd Floor, Pediatric Wing, City Children Hospital',
        DatabaseTables.colDoctorContactNumber: '+63 920 345 6789',
        DatabaseTables.colDoctorDescription:
            'Dedicated pediatrician focusing on newborn care, child development milestones, and comprehensive vaccination schedules.',
        DatabaseTables.colDoctorIsFavorite: 0,
      },
    ];

    for (final doc in sampleDoctors) {
      await db.insert(
        DatabaseTables.tableDoctors,
        doc,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    // 3. Seed Medical Records for Demo Patient
    final record1Id = await db.insert(
      DatabaseTables.tableMedicalRecords,
      {
        DatabaseTables.colRecordTitle: 'Complete Blood Count (CBC) Results',
        DatabaseTables.colRecordCategoryId: 2, // Lab Results
        DatabaseTables.colRecordDescription: 'Routine blood test showing normal hemoglobin and WBC levels.',
        DatabaseTables.colRecordDate: '2024-02-10',
        DatabaseTables.colRecordDoctorName: 'Dr. Maria Santos, MD',
        DatabaseTables.colRecordFacilityName: 'St. Luke Clinical Laboratory',
        DatabaseTables.colRecordCreatedAt: DateTime.now().toIso8601String(),
        DatabaseTables.colRecordUpdatedAt: DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );

    final record2Id = await db.insert(
      DatabaseTables.tableMedicalRecords,
      {
        DatabaseTables.colRecordTitle: 'Amoxicillin Allergy Consultation Note',
        DatabaseTables.colRecordCategoryId: 5, // Clinical Notes
        DatabaseTables.colRecordDescription: 'Patient experienced mild hives after penicillin intake. Switched to Azithromycin.',
        DatabaseTables.colRecordDate: '2024-01-15',
        DatabaseTables.colRecordDoctorName: 'Dr. Maria Santos, MD',
        DatabaseTables.colRecordFacilityName: 'St. Luke Family Care Clinic',
        DatabaseTables.colRecordCreatedAt: DateTime.now().toIso8601String(),
        DatabaseTables.colRecordUpdatedAt: DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );

    // 4. Ensure demo accounts and sharing session
    await _ensureDemoAccounts(db);

    // Seed sharing session if not exists
    final sessionCheck = await db.query(
      DatabaseTables.tableSharingSessions,
      where: '${DatabaseTables.colSessionAccessCode} = ?',
      whereArgs: ['MED-8942'],
    );

    if (sessionCheck.isEmpty && record1Id > 0) {
      final patientRes = await db.query(DatabaseTables.tablePatients, limit: 1);
      final doctorRes = await db.query(
        DatabaseTables.tableDoctors,
        where: '${DatabaseTables.colDoctorFullName} = ?',
        whereArgs: ['Dr. Maria Santos, MD'],
        limit: 1,
      );

      if (patientRes.isNotEmpty && doctorRes.isNotEmpty) {
        final patientId = patientRes.first[DatabaseTables.colPatientId] as int;
        final doctorId = doctorRes.first[DatabaseTables.colDoctorId] as int;
        final nowIso = DateTime.now().toIso8601String();
        final expiresAt = DateTime.now().add(const Duration(days: 7)).toIso8601String();

        final sessionId = await db.insert(
          DatabaseTables.tableSharingSessions,
          {
            DatabaseTables.colSessionPatientId: patientId,
            DatabaseTables.colSessionAccessCode: 'MED-8942',
            DatabaseTables.colSessionDoctorId: doctorId,
            DatabaseTables.colSessionExpiresAt: expiresAt,
            DatabaseTables.colSessionIsRevoked: 0,
            DatabaseTables.colSessionCreatedAt: nowIso,
          },
        );

        if (sessionId > 0) {
          await db.insert(
            DatabaseTables.tableSharedRecords,
            {
              DatabaseTables.colSharedSessionId: sessionId,
              DatabaseTables.colSharedRecordId: record1Id,
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
          if (record2Id > 0) {
            await db.insert(
              DatabaseTables.tableSharedRecords,
              {
                DatabaseTables.colSharedSessionId: sessionId,
                DatabaseTables.colSharedRecordId: record2Id,
              },
              conflictAlgorithm: ConflictAlgorithm.ignore,
            );
          }
        }
      }
    }
  }

  Future<void> _ensureDemoAccounts(Database db) async {
    final nowIso = DateTime.now().toIso8601String();

    // 1. Patient Demo User
    final patientUserCheck = await db.query(
      DatabaseTables.tableUsers,
      where: '${DatabaseTables.colUserEmail} = ?',
      whereArgs: ['patient.demo@medinotes.test'],
    );

    int patientUserId;
    if (patientUserCheck.isEmpty) {
      final patientSalt = PasswordHasher.generateSalt();
      final patientHash = PasswordHasher.hashPassword('Demo1234!', patientSalt);
      patientUserId = await db.insert(
        DatabaseTables.tableUsers,
        {
          DatabaseTables.colUserEmail: 'patient.demo@medinotes.test',
          DatabaseTables.colUserPasswordHash: patientHash,
          DatabaseTables.colUserPasswordSalt: patientSalt,
          DatabaseTables.colUserRole: 'patient',
          DatabaseTables.colUserCreatedAt: nowIso,
        },
      );
    } else {
      patientUserId = patientUserCheck.first[DatabaseTables.colUserId] as int;
    }

    // Patient Profile
    final patientProfileCheck = await db.query(DatabaseTables.tablePatients, limit: 1);
    if (patientProfileCheck.isEmpty) {
      await db.insert(
        DatabaseTables.tablePatients,
        {
          DatabaseTables.colPatientUserId: patientUserId,
          DatabaseTables.colPatientFullName: 'Juan Dela Cruz',
          DatabaseTables.colPatientBirthDate: '1990-05-15',
          DatabaseTables.colPatientSex: 'Male',
          DatabaseTables.colPatientBloodType: 'O+',
          DatabaseTables.colPatientContactNumber: '+63 917 888 9999',
          DatabaseTables.colPatientEmergencyContact: 'Maria Dela Cruz (+63 917 777 8888)',
          DatabaseTables.colPatientAllergies: 'Penicillin, Shellfish',
          DatabaseTables.colPatientCreatedAt: nowIso,
          DatabaseTables.colPatientUpdatedAt: nowIso,
        },
      );
    } else {
      await db.update(
        DatabaseTables.tablePatients,
        {DatabaseTables.colPatientUserId: patientUserId},
        where: '${DatabaseTables.colPatientUserId} IS NULL',
      );
    }

    // 2. Doctor Demo User
    final doctorUserCheck = await db.query(
      DatabaseTables.tableUsers,
      where: '${DatabaseTables.colUserEmail} = ?',
      whereArgs: ['doctor.demo@medinotes.test'],
    );

    int doctorUserId;
    if (doctorUserCheck.isEmpty) {
      final doctorSalt = PasswordHasher.generateSalt();
      final doctorHash = PasswordHasher.hashPassword('Demo1234!', doctorSalt);
      doctorUserId = await db.insert(
        DatabaseTables.tableUsers,
        {
          DatabaseTables.colUserEmail: 'doctor.demo@medinotes.test',
          DatabaseTables.colUserPasswordHash: doctorHash,
          DatabaseTables.colUserPasswordSalt: doctorSalt,
          DatabaseTables.colUserRole: 'doctor',
          DatabaseTables.colUserCreatedAt: nowIso,
        },
      );
    } else {
      doctorUserId = doctorUserCheck.first[DatabaseTables.colUserId] as int;
    }

    // Doctor Profile (Dr. Maria Santos)
    final doctorProfileCheck = await db.query(
      DatabaseTables.tableDoctors,
      where: '${DatabaseTables.colDoctorFullName} = ?',
      whereArgs: ['Dr. Maria Santos, MD'],
      limit: 1,
    );
    if (doctorProfileCheck.isEmpty) {
      await db.insert(
        DatabaseTables.tableDoctors,
        {
          DatabaseTables.colDoctorUserId: doctorUserId,
          DatabaseTables.colDoctorFullName: 'Dr. Maria Santos, MD',
          DatabaseTables.colDoctorSpecialty: 'General Medicine',
          DatabaseTables.colDoctorClinicName: 'St. Luke Family Care Clinic',
          DatabaseTables.colDoctorAddress: 'Suite 302, Medical Arts Bldg, Metro Hospital',
          DatabaseTables.colDoctorContactNumber: '+63 917 123 4567',
          DatabaseTables.colDoctorDescription:
              'Family physician with over 12 years of experience providing comprehensive primary care and preventive health checkups.',
          DatabaseTables.colDoctorIsFavorite: 1,
        },
      );
    } else {
      await db.update(
        DatabaseTables.tableDoctors,
        {DatabaseTables.colDoctorUserId: doctorUserId},
        where: '${DatabaseTables.colDoctorFullName} = ? AND ${DatabaseTables.colDoctorUserId} IS NULL',
        whereArgs: ['Dr. Maria Santos, MD'],
      );
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    final path = DatabaseMigrations.buildPath(
      oldVersion: oldVersion,
      newVersion: newVersion,
    );

    for (final migration in path) {
      await migration.migrate(db);
    }

    // Ensure demo accounts are seeded after upgrade
    await _ensureDemoAccounts(db);
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}
