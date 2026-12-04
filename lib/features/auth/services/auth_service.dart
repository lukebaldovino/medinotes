import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/database/database_helper.dart';
import '../../../core/database/database_tables.dart';
import '../../../core/security/password_hasher.dart';
import '../models/user_role.dart';

abstract class IAuthService {
  Future<AuthResult> signInPatient({
    required String email,
    required String password,
  });

  Future<AuthResult> signInDoctor({
    required String email,
    required String password,
  });

  Future<void> signOut();

  Future<AuthResult?> getCurrentSession();
}

/// 100% Local Authentication Service querying SQLite `users` table with salted password hashes.
class LocalAuthService implements IAuthService {
  final DatabaseHelper _dbHelper;
  final FlutterSecureStorage _storage;

  static const String keyUserId = 'medinotes_local_user_id';
  static const String keyUserEmail = 'medinotes_local_user_email';
  static const String keyUserRole = 'medinotes_local_user_role';

  LocalAuthService({
    DatabaseHelper? dbHelper,
    FlutterSecureStorage? storage,
  })  : _dbHelper = dbHelper ?? DatabaseHelper.instance,
        _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<AuthResult> signInPatient({
    required String email,
    required String password,
  }) async {
    return _authenticateRole(
      email: email,
      password: password,
      requiredRole: UserRole.patient,
      roleMismatchMessage:
          'This account is registered as a Doctor. Please use the Doctor Login page.',
    );
  }

  @override
  Future<AuthResult> signInDoctor({
    required String email,
    required String password,
  }) async {
    return _authenticateRole(
      email: email,
      password: password,
      requiredRole: UserRole.doctor,
      roleMismatchMessage:
          'This account is registered as a Patient. Please use the Patient Login page.',
    );
  }

  Future<AuthResult> _authenticateRole({
    required String email,
    required String password,
    required UserRole requiredRole,
    required String roleMismatchMessage,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final db = await _dbHelper.database;

    final results = await db.query(
      DatabaseTables.tableUsers,
      where: '${DatabaseTables.colUserEmail} = ?',
      whereArgs: [cleanEmail],
      limit: 1,
    );

    if (results.isEmpty) {
      return AuthResult.failure('Invalid email or password.');
    }

    final row = results.first;
    final storedSalt = row[DatabaseTables.colUserPasswordSalt] as String;
    final storedHash = row[DatabaseTables.colUserPasswordHash] as String;
    final roleStr = row[DatabaseTables.colUserRole] as String;
    final userId = row[DatabaseTables.colUserId].toString();

    final isValidPassword = PasswordHasher.verifyPassword(
      inputPassword: password,
      salt: storedSalt,
      expectedHash: storedHash,
    );

    if (!isValidPassword) {
      return AuthResult.failure('Invalid email or password.');
    }

    final userRole = UserRole.fromString(roleStr);

    if (userRole != requiredRole) {
      return AuthResult.failure(roleMismatchMessage);
    }

    await _persistSession(userId, cleanEmail, requiredRole);

    return AuthResult.success(
      userId: userId,
      email: cleanEmail,
      role: requiredRole,
    );
  }

  @override
  Future<void> signOut() async {
    await _storage.delete(key: keyUserId);
    await _storage.delete(key: keyUserEmail);
    await _storage.delete(key: keyUserRole);
  }

  @override
  Future<AuthResult?> getCurrentSession() async {
    final userId = await _storage.read(key: keyUserId);
    final email = await _storage.read(key: keyUserEmail);
    final roleStr = await _storage.read(key: keyUserRole);

    final role = UserRole.fromString(roleStr);
    if (userId != null && email != null && role != null) {
      return AuthResult.success(
        userId: userId,
        email: email,
        role: role,
      );
    }
    return null;
  }

  Future<void> _persistSession(String userId, String email, UserRole role) async {
    await _storage.write(key: keyUserId, value: userId);
    await _storage.write(key: keyUserEmail, value: email);
    await _storage.write(key: keyUserRole, value: role.value);
  }
}
