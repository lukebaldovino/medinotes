import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../providers/app_lock_provider.dart';

/// Security section for the Profile screen. Renders nothing if no
/// [AppLockProvider] is available (e.g. in widget tests).
class AppLockSettingsCard extends StatelessWidget {
  const AppLockSettingsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<AppLockProvider?>();
    if (lock == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.security_rounded, size: 20, color: AppColors.primary),
              SizedBox(width: 10),
              Text(
                'Security',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const Divider(height: 24, color: AppColors.border),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'App Lock',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Require fingerprint, face, or screen lock when opening MediNotes.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            value: lock.isEnabled,
            onChanged: lock.isAuthenticating
                ? null
                : (value) async {
                    final messenger = ScaffoldMessenger.of(context);
                    final ok = await lock.setEnabled(value);
                    if (!ok && lock.lastError != null) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(lock.lastError!),
                          backgroundColor: AppColors.warning,
                        ),
                      );
                    }
                  },
          ),
        ],
      ),
    );
  }
}
