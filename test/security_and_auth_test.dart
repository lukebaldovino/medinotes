import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medinotes/core/security/password_hasher.dart';
import 'package:medinotes/features/auth/models/user_role.dart';
import 'package:medinotes/features/auth/providers/auth_provider.dart';
import 'package:medinotes/features/auth/screens/doctor_login_screen.dart';
import 'package:medinotes/features/auth/screens/patient_login_screen.dart';
import 'package:medinotes/features/auth/services/auth_service.dart';
import 'package:provider/provider.dart';

class _FakeAuthService implements IAuthService {
  @override
  Future<AuthResult?> getCurrentSession() async => null;

  @override
  Future<AuthResult> signInDoctor({required String email, required String password}) async =>
      AuthResult.failure('stub');

  @override
  Future<AuthResult> signInPatient({required String email, required String password}) async =>
      AuthResult.failure('stub');

  @override
  Future<void> signOut() async {}
}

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

  group('Login Password Masking Tests', () {
    testWidgets('PatientLoginScreen obscures password by default and toggles', (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AuthProvider(authService: _FakeAuthService()),
          child: const MaterialApp(home: PatientLoginScreen()),
        ),
      );

      final fields = tester.widgetList<EditableText>(find.byType(EditableText)).toList();
      expect(fields.length, 2);
      expect(fields[0].obscureText, isFalse);
      expect(fields[1].obscureText, isTrue);

      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();

      final toggledFields = tester.widgetList<EditableText>(find.byType(EditableText)).toList();
      expect(toggledFields[1].obscureText, isFalse);
    });

    testWidgets('DoctorLoginScreen obscures password by default and toggles', (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AuthProvider(authService: _FakeAuthService()),
          child: const MaterialApp(home: DoctorLoginScreen()),
        ),
      );

      final fields = tester.widgetList<EditableText>(find.byType(EditableText)).toList();
      expect(fields.length, 2);
      expect(fields[0].obscureText, isFalse);
      expect(fields[1].obscureText, isTrue);

      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();

      final toggledFields = tester.widgetList<EditableText>(find.byType(EditableText)).toList();
      expect(toggledFields[1].obscureText, isFalse);
    });
  });
}
