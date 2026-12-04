import 'package:flutter_test/flutter_test.dart';
import 'package:medinotes/core/security/password_hasher.dart';
import 'package:medinotes/features/auth/models/user_role.dart';

void main() {
  group('PasswordHasher Unit Tests', () {
    test('generateSalt returns non-empty random hex salt', () {
      final salt1 = PasswordHasher.generateSalt();
      final salt2 = PasswordHasher.generateSalt();

      expect(salt1.length, equals(32)); // 16 bytes = 32 hex chars
      expect(salt2.length, equals(32));
      expect(salt1, isNot(equals(salt2)));
    });

    test('hashPassword produces deterministic SHA-256 output for same input', () {
      final salt = PasswordHasher.generateSalt();
      final hash1 = PasswordHasher.hashPassword('Demo1234!', salt);
      final hash2 = PasswordHasher.hashPassword('Demo1234!', salt);

      expect(hash1, equals(hash2));
      expect(hash1.length, equals(64)); // SHA-256 = 64 hex chars
    });

    test('verifyPassword validates correct password and rejects wrong password', () {
      final salt = PasswordHasher.generateSalt();
      final hash = PasswordHasher.hashPassword('SecretPass123', salt);

      final isMatch = PasswordHasher.verifyPassword(
        inputPassword: 'SecretPass123',
        salt: salt,
        expectedHash: hash,
      );

      final isWrongMatch = PasswordHasher.verifyPassword(
        inputPassword: 'WrongPassword',
        salt: salt,
        expectedHash: hash,
      );

      expect(isMatch, isTrue);
      expect(isWrongMatch, isFalse);
    });
  });

  group('UserRole Model Tests', () {
    test('UserRole.fromString parses valid roles correctly', () {
      expect(UserRole.fromString('patient'), equals(UserRole.patient));
      expect(UserRole.fromString('PATIENT'), equals(UserRole.patient));
      expect(UserRole.fromString('doctor'), equals(UserRole.doctor));
      expect(UserRole.fromString('Doctor'), equals(UserRole.doctor));
      expect(UserRole.fromString('invalid_role'), isNull);
      expect(UserRole.fromString(null), isNull);
    });
  });
}
