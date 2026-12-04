import 'package:flutter/foundation.dart';
import '../services/sharing_service.dart';

class SharingProvider with ChangeNotifier {
  final SharingService _sharingService;

  List<SharingSessionModel> _sessions = [];
  bool _isLoading = false;
  String? _errorMessage;

  SharingProvider({SharingService? sharingService})
      : _sharingService = sharingService ?? SharingService();

  List<SharingSessionModel> get sessions => _sessions;
  List<SharingSessionModel> get activeSessions =>
      _sessions.where((s) => s.isActive).toList();

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadPatientSessions(int patientId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _sessions = await _sharingService.getPatientSharingSessions(patientId);
    } catch (e) {
      _errorMessage = 'Failed to load sharing sessions: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<SharingSessionModel?> createSession({
    required int patientId,
    required List<int> recordIds,
    required Duration duration,
    int? doctorId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final session = await _sharingService.createSharingSession(
        patientId: patientId,
        recordIds: recordIds,
        duration: duration,
        doctorId: doctorId,
      );
      await loadPatientSessions(patientId);
      return session;
    } catch (e) {
      _errorMessage = 'Failed to generate sharing session: $e';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> revokeSession({
    required int sessionId,
    required int patientId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final success = await _sharingService.revokeSharingSession(sessionId);
      await loadPatientSessions(patientId);
      return success;
    } catch (e) {
      _errorMessage = 'Failed to revoke sharing session: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
