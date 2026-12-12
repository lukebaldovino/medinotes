import '../core/database/database_tables.dart';

class Patient {
  final int? id;
  final String fullName;
  final String birthDate; // ISO-8601 YYYY-MM-DD
  final String sex;
  final String? bloodType;
  final String? contactNumber;
  final String? emergencyContact;
  final String? allergies;

  /// Relative path (from the app documents directory) of the profile photo.
  final String? profileImagePath;
  final String createdAt;
  final String updatedAt;

  Patient({
    this.id,
    required this.fullName,
    required this.birthDate,
    required this.sex,
    this.bloodType,
    this.contactNumber,
    this.emergencyContact,
    this.allergies,
    this.profileImagePath,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DatabaseTables.colPatientId: id,
      DatabaseTables.colPatientFullName: fullName,
      DatabaseTables.colPatientBirthDate: birthDate,
      DatabaseTables.colPatientSex: sex,
      DatabaseTables.colPatientBloodType: bloodType,
      DatabaseTables.colPatientContactNumber: contactNumber,
      DatabaseTables.colPatientEmergencyContact: emergencyContact,
      DatabaseTables.colPatientAllergies: allergies,
      DatabaseTables.colPatientProfileImagePath: profileImagePath,
      DatabaseTables.colPatientCreatedAt: createdAt,
      DatabaseTables.colPatientUpdatedAt: updatedAt,
    };
  }

  factory Patient.fromMap(Map<String, dynamic> map) {
    return Patient(
      id: map[DatabaseTables.colPatientId] as int?,
      fullName: map[DatabaseTables.colPatientFullName] as String? ?? '',
      birthDate: map[DatabaseTables.colPatientBirthDate] as String? ?? '',
      sex: map[DatabaseTables.colPatientSex] as String? ?? '',
      bloodType: map[DatabaseTables.colPatientBloodType] as String?,
      contactNumber: map[DatabaseTables.colPatientContactNumber] as String?,
      emergencyContact: map[DatabaseTables.colPatientEmergencyContact] as String?,
      allergies: map[DatabaseTables.colPatientAllergies] as String?,
      profileImagePath: map[DatabaseTables.colPatientProfileImagePath] as String?,
      createdAt: map[DatabaseTables.colPatientCreatedAt] as String? ?? '',
      updatedAt: map[DatabaseTables.colPatientUpdatedAt] as String? ?? '',
    );
  }

  /// Returns a copy with the given fields replaced.
  ///
  /// Nullable fields are cleared by passing [clearBloodType], [clearContactNumber],
  /// [clearEmergencyContact], [clearAllergies] or [clearProfileImagePath]; passing `null` for the
  /// corresponding value argument keeps the current value.
  Patient copyWith({
    int? id,
    String? fullName,
    String? birthDate,
    String? sex,
    String? bloodType,
    String? contactNumber,
    String? emergencyContact,
    String? allergies,
    String? profileImagePath,
    String? createdAt,
    String? updatedAt,
    bool clearBloodType = false,
    bool clearContactNumber = false,
    bool clearEmergencyContact = false,
    bool clearAllergies = false,
    bool clearProfileImagePath = false,
  }) {
    return Patient(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      birthDate: birthDate ?? this.birthDate,
      sex: sex ?? this.sex,
      bloodType: clearBloodType ? null : bloodType ?? this.bloodType,
      contactNumber:
          clearContactNumber ? null : contactNumber ?? this.contactNumber,
      emergencyContact:
          clearEmergencyContact ? null : emergencyContact ?? this.emergencyContact,
      allergies: clearAllergies ? null : allergies ?? this.allergies,
      profileImagePath: clearProfileImagePath
          ? null
          : profileImagePath ?? this.profileImagePath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
