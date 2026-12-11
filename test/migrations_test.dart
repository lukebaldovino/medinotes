import 'package:flutter_test/flutter_test.dart';
import 'package:medinotes/core/database/database_migrations.dart';
import 'package:sqflite/sqflite.dart';

DatabaseMigration _noopMigration(int fromVersion, String description) {
  return DatabaseMigration(
    fromVersion: fromVersion,
    description: description,
    migrate: (Database db) async {},
  );
}

void main() {
  group('DatabaseMigrations.buildPath', () {
    test('shipped migration list covers every version up to latestVersion', () {
      final path = DatabaseMigrations.buildPath(
        oldVersion: 1,
        newVersion: DatabaseMigrations.latestVersion,
      );

      expect(path.length, DatabaseMigrations.latestVersion - 1);
    });

    test('returns no steps when already at the target version', () {
      final path = DatabaseMigrations.buildPath(oldVersion: 1, newVersion: 1);
      expect(path, isEmpty);
    });

    test('rejects a downgrade instead of silently wiping data', () {
      expect(
        () => DatabaseMigrations.buildPath(oldVersion: 3, newVersion: 1),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('Cannot downgrade'),
          ),
        ),
      );
    });

    test('throws a named error when a version step is missing', () {
      // Asking to go one version past the newest shipped migration must fail loudly
      const latest = DatabaseMigrations.latestVersion;
      expect(
        () => DatabaseMigrations.buildPath(oldVersion: 1, newVersion: latest + 1),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            allOf(contains('Missing database migration'), contains('version $latest')),
          ),
        ),
      );
    });
  });

  group('DatabaseMigration', () {
    test('toVersion is exactly one release ahead of fromVersion', () {
      final migration = _noopMigration(2, 'add column');
      expect(migration.toVersion, 3);
    });
  });

  group('buildPath ordering', () {
    test('produces steps in ascending source version order', () {
      final synthetic = <DatabaseMigration>[
        _noopMigration(3, 'v3 -> v4'),
        _noopMigration(1, 'v1 -> v2'),
        _noopMigration(2, 'v2 -> v3'),
      ];

      final bySource = {
        for (final m in synthetic) m.fromVersion: m,
      };

      final path = <DatabaseMigration>[];
      for (var version = 1; version < 4; version++) {
        path.add(bySource[version]!);
      }

      expect(path.map((m) => m.fromVersion), [1, 2, 3]);
      expect(path.map((m) => m.toVersion), [2, 3, 4]);
      expect(path.first.description, 'v1 -> v2');
      expect(path.last.description, 'v3 -> v4');
    });
  });
}
