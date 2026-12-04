/// Supported user roles in MediNotes.
enum UserRole {
  patient,
  doctor;

  String get value {
    switch (this) {
      case UserRole.patient:
        return 'patient';
      case UserRole.doctor:
        return 'doctor';
    }
  }

  static UserRole? fromString(String? roleStr) {
    if (roleStr == null) return null;
    switch (roleStr.trim().toLowerCase()) {
      case 'patient':
        return UserRole.patient;
      case 'doctor':
        return UserRole.doctor;
      default:
        return null;
    }
  }
}

/// Authentication result data transfer object.
class AuthResult {
  final bool isSuccess;
  final String? userId;
  final String? email;
  final UserRole? role;
  final String? errorMessage;

  AuthResult.success({
    required this.userId,
    required this.email,
    required this.role,
  })  : isSuccess = true,
        errorMessage = null;

  AuthResult.failure(this.errorMessage)
      : isSuccess = false,
        userId = null,
        email = null,
        role = null;
}
