import 'package:flutter_test/flutter_test.dart';
import 'package:medinotes/features/sharing/services/sharing_service.dart';

void main() {
  group('SharingSessionModel Unit Tests', () {
    test('SharingSessionModel correctly determines active vs expired sessions', () {
      final now = DateTime.now();
      final activeSession = SharingSessionModel(
        id: 1,
        patientId: 1,
        accessCode: 'MED-8942',
        expiresAt: now.add(const Duration(hours: 2)),
        isRevoked: false,
        createdAt: now,
        recordCount: 3,
      );

      final expiredSession = SharingSessionModel(
        id: 2,
        patientId: 1,
        accessCode: 'MED-1234',
        expiresAt: now.subtract(const Duration(hours: 1)),
        isRevoked: false,
        createdAt: now.subtract(const Duration(hours: 5)),
        recordCount: 2,
      );

      final revokedSession = SharingSessionModel(
        id: 3,
        patientId: 1,
        accessCode: 'MED-9999',
        expiresAt: now.add(const Duration(hours: 12)),
        isRevoked: true,
        createdAt: now,
        recordCount: 1,
      );

      expect(activeSession.isActive, isTrue);
      expect(expiredSession.isActive, isFalse);
      expect(revokedSession.isActive, isFalse);
    });

    test('SharingSessionModel remainingTime returns Duration.zero for expired sessions', () {
      final now = DateTime.now();
      final expiredSession = SharingSessionModel(
        id: 2,
        patientId: 1,
        accessCode: 'MED-1234',
        expiresAt: now.subtract(const Duration(hours: 1)),
        isRevoked: false,
        createdAt: now.subtract(const Duration(hours: 5)),
        recordCount: 2,
      );

      expect(expiredSession.remainingTime, equals(Duration.zero));
    });
  });
}
