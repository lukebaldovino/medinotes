import 'dart:io';

import 'package:flutter/foundation.dart';
import '../core/storage/file_storage_service.dart';
import '../models/patient.dart';
import '../repositories/patient_repository.dart';

class PatientProvider with ChangeNotifier {
  final PatientRepository _repository;
  final FileStorageService _fileStorage;

  Patient? _patient;
  bool _isLoading = false;
  String? _errorMessage;

  PatientProvider({PatientRepository? repository, FileStorageService? fileStorage})
      : _repository = repository ?? SqlitePatientRepository(),
        _fileStorage = fileStorage ?? FileStorageService.instance;

  Patient? get patient => _patient;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasProfile => _patient != null;

  /// Returns calculated age in years from birthDate (YYYY-MM-DD), or null if invalid or in the future.
  int? get age {
    if (_patient == null || _patient!.birthDate.isEmpty) return null;
    try {
      final dob = DateTime.parse(_patient!.birthDate);
      final today = DateTime.now();
      if (dob.isAfter(today)) return null;
      int age = today.year - dob.year;
      if (today.month < dob.month || (today.month == dob.month && today.day < dob.day)) {
        age--;
      }
      return age < 0 ? null : age;
    } catch (_) {
      return null;
    }
  }

  /// Returns user initials for avatar.
  String get initials {
    if (_patient == null || _patient!.fullName.trim().isEmpty) return '?';
    final clean = _patient!.fullName
        .replaceAll(RegExp(r'^(Dr\.|Dra\.|Mr\.|Mrs\.|Ms\.|Atty\.|Prof\.)\s*', caseSensitive: false), '')
        .trim();
    if (clean.isEmpty) return '?';
    final parts = clean.split(RegExp(r'\s+'));
    final validParts = parts.where((p) => p.isNotEmpty).toList();
    if (validParts.length >= 2 && validParts[0].isNotEmpty && validParts[1].isNotEmpty) {
      return '${validParts[0][0]}${validParts[1][0]}'.toUpperCase();
    }
    if (validParts.isNotEmpty && validParts[0].isNotEmpty) {
      return validParts[0][0].toUpperCase();
    }
    return '?';
  }

  Future<void> loadProfile() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _patient = await _repository.getPatient();
    } catch (e) {
      _errorMessage = 'Failed to load patient profile: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Saves the profile. Pass [newPhoto] to replace the profile picture, or
  /// [removePhoto] to clear it. The previous photo file is deleted only after
  /// the database update succeeds, so a failed save never loses the old photo.
  Future<bool> saveProfile(
    Patient patient, {
    File? newPhoto,
    bool removePhoto = false,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final previousPhotoPath = _patient?.profileImagePath;
    String? savedPhotoPath;

    try {
      var toSave = patient;
      if (newPhoto != null) {
        savedPhotoPath = await _fileStorage.saveProfileImage(sourceFile: newPhoto);
        toSave = toSave.copyWith(profileImagePath: savedPhotoPath);
      } else if (removePhoto) {
        toSave = toSave.copyWith(clearProfileImagePath: true);
      }

      _patient = await _repository.savePatient(toSave);

      final currentPhotoPath = _patient?.profileImagePath;
      if (previousPhotoPath != null && previousPhotoPath != currentPhotoPath) {
        await _fileStorage.deleteFile(previousPhotoPath);
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      // Don't leave an orphaned copy behind if the database write failed.
      if (savedPhotoPath != null) {
        await _fileStorage.deleteFile(savedPhotoPath);
      }
      _errorMessage = 'Failed to save patient profile: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
