import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

/// Cryptographic password hashing helper for secure local authentication.
///
/// Plaintext passwords are NEVER saved to disk or SQLite. Instead, a random 16-byte
/// salt is generated per user, and the password is saved as a SHA-256 digest.
class PasswordHasher {
  PasswordHasher._();

  /// Generates a cryptographically secure 16-byte random hex salt string.
  static String generateSalt([int length = 16]) {
    final random = Random.secure();
    final values = List<int>.generate(length, (i) => random.nextInt(256));
    return values.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Computes SHA-256 hash digest of [password] combined with [salt].
  static String hashPassword(String password, String salt) {
    final bytes = utf8.encode('$password::$salt');
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Verifies whether [inputPassword] matches the stored [expectedHash] when combined with [salt].
  static bool verifyPassword({
    required String inputPassword,
    required String salt,
    required String expectedHash,
  }) {
    final computedHash = hashPassword(inputPassword, salt);
    // Constant-time string comparison to prevent timing side-channel attacks
    if (computedHash.length != expectedHash.length) return false;
    int result = 0;
    for (int i = 0; i < computedHash.length; i++) {
      result |= computedHash.codeUnitAt(i) ^ expectedHash.codeUnitAt(i);
    }
    return result == 0;
  }
}
