import 'package:sqflite/sqflite.dart';
import 'database_tables.dart';

/// A single forward-only schema change that upgrades the database from
/// [fromVersion] to `fromVersion + 1`.
class DatabaseMigration {
  final int fromVersion;
  final String description;
  final Future<void> Function(Database db) migrate;

  const DatabaseMigration({
    required this.fromVersion,
    required this.description,
    required this.migrate,
  });

  int get toVersion => fromVersion + 1;
}

class DatabaseMigrations {
  DatabaseMigrations._();

  /// Target schema version.
  static const int latestVersion = 3;

  /// Ordered list of migrations.
  static final List<DatabaseMigration> all = <DatabaseMigration>[
    DatabaseMigration(
      fromVersion: 1,
      description: 'Add users, user_id linkages, and sharing_sessions tables for multi-role security',
      migrate: (Database db) async {
        // 1. Create Users Table
        await db.execute('''
          CREATE TABLE IF NOT EXISTS ${DatabaseTables.tableUsers} (
            ${DatabaseTables.colUserId} INTEGER PRIMARY KEY AUTOINCREMENT,
            ${DatabaseTables.colUserEmail} TEXT NOT NULL UNIQUE,
            ${DatabaseTables.colUserPasswordHash} TEXT NOT NULL,
            ${DatabaseTables.colUserPasswordSalt} TEXT NOT NULL,
            ${DatabaseTables.colUserRole} TEXT NOT NULL,
            ${DatabaseTables.colUserCreatedAt} TEXT NOT NULL
          );
        ''');

        // 2. Add user_id column to patients table
        try {
          await db.execute('''
            ALTER TABLE ${DatabaseTables.tablePatients}
            ADD COLUMN ${DatabaseTables.colPatientUserId} INTEGER REFERENCES ${DatabaseTables.tableUsers} (${DatabaseTables.colUserId}) ON DELETE CASCADE;
          ''');
        } catch (_) {}

        // 3. Add user_id column to doctors table
        try {
          await db.execute('''
            ALTER TABLE ${DatabaseTables.tableDoctors}
            ADD COLUMN ${DatabaseTables.colDoctorUserId} INTEGER REFERENCES ${DatabaseTables.tableUsers} (${DatabaseTables.colUserId}) ON DELETE SET NULL;
          ''');
        } catch (_) {}

        // 4. Create Sharing Sessions Table
        await db.execute('''
          CREATE TABLE IF NOT EXISTS ${DatabaseTables.tableSharingSessions} (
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

        // 5. Create Shared Records Junction Table
        await db.execute('''
          CREATE TABLE IF NOT EXISTS ${DatabaseTables.tableSharedRecords} (
            ${DatabaseTables.colSharedSessionId} INTEGER NOT NULL,
            ${DatabaseTables.colSharedRecordId} INTEGER NOT NULL,
            PRIMARY KEY (${DatabaseTables.colSharedSessionId}, ${DatabaseTables.colSharedRecordId}),
            FOREIGN KEY (${DatabaseTables.colSharedSessionId}) 
              REFERENCES ${DatabaseTables.tableSharingSessions} (${DatabaseTables.colSessionId}) ON DELETE CASCADE,
            FOREIGN KEY (${DatabaseTables.colSharedRecordId}) 
              REFERENCES ${DatabaseTables.tableMedicalRecords} (${DatabaseTables.colRecordId}) ON DELETE CASCADE
          );
        ''');

        // Indexes
        await db.execute('''
          CREATE INDEX IF NOT EXISTS idx_users_email 
          ON ${DatabaseTables.tableUsers} (${DatabaseTables.colUserEmail});
        ''');
        await db.execute('''
          CREATE INDEX IF NOT EXISTS idx_sharing_sessions_code 
          ON ${DatabaseTables.tableSharingSessions} (${DatabaseTables.colSessionAccessCode});
        ''');
      },
    ),
    DatabaseMigration(
      fromVersion: 2,
      description: 'Add profile_image_path to patients for profile pictures',
      migrate: (Database db) async {
        final columns = await db.rawQuery(
          'PRAGMA table_info(${DatabaseTables.tablePatients})',
        );
        final hasColumn = columns.any(
          (c) => c['name'] == DatabaseTables.colPatientProfileImagePath,
        );
        if (!hasColumn) {
          await db.execute('''
            ALTER TABLE ${DatabaseTables.tablePatients}
            ADD COLUMN ${DatabaseTables.colPatientProfileImagePath} TEXT;
          ''');
        }
      },
    ),
  ];

  static List<DatabaseMigration> buildPath({
    required int oldVersion,
    required int newVersion,
  }) {
    if (newVersion < oldVersion) {
      throw StateError(
        'Cannot downgrade database from version $oldVersion to $newVersion.',
      );
    }

    if (newVersion == oldVersion) return const <DatabaseMigration>[];

    final bySourceVersion = <int, DatabaseMigration>{};
    for (final migration in all) {
      final existing = bySourceVersion[migration.fromVersion];
      if (existing != null) {
        throw StateError(
          'Duplicate migrations from version ${migration.fromVersion}.',
        );
      }
      bySourceVersion[migration.fromVersion] = migration;
    }

    final path = <DatabaseMigration>[];
    for (var version = oldVersion; version < newVersion; version++) {
      final migration = bySourceVersion[version];
      if (migration == null) {
        throw StateError(
          'Missing database migration from version $version to ${version + 1}.',
        );
      }
      path.add(migration);
    }

    return path;
  }
}
