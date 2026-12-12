import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/storage/file_storage_service.dart';
import '../../../core/widgets/category_badge.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../app_lock/providers/app_lock_provider.dart';
import '../providers/doctor_dashboard_provider.dart';

class PatientRecordViewerScreen extends StatelessWidget {
  final SharedSessionSummary sessionSummary;

  const PatientRecordViewerScreen({
    super.key,
    required this.sessionSummary,
  });

  @override
  Widget build(BuildContext context) {
    final patient = sessionSummary.patient;
    final records = sessionSummary.records;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(patient.fullName),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.lock_clock_outlined, size: 14, color: AppColors.secondary),
                SizedBox(width: 4),
                Text(
                  'READ ONLY',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Patient Basic Info Header Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ProfileAvatar(
                          radius: 26,
                          initials: patient.fullName.isNotEmpty ? patient.fullName[0].toUpperCase() : 'P',
                          imagePath: patient.profileImagePath,
                          backgroundColor: AppColors.primaryContainer,
                          foregroundColor: AppColors.primary,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                patient.fullName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Sex: ${patient.sex} • DOB: ${patient.birthDate}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: _InfoTile(
                            label: 'Blood Type',
                            value: patient.bloodType ?? 'Unknown',
                            icon: Icons.opacity_rounded,
                            color: AppColors.error,
                          ),
                        ),
                        Expanded(
                          child: _InfoTile(
                            label: 'Contact',
                            value: patient.contactNumber ?? 'None',
                            icon: Icons.phone_outlined,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    if (patient.allergies != null && patient.allergies!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.errorContainer.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Allergies: ${patient.allergies}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Authorized Shared Records',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${records.length} Item(s)',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (records.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32.0),
                child: Center(
                  child: Text(
                    'No medical records were included in this sharing session.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: records.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final record = records[index];

                  return Card(
                    elevation: 1,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CategoryBadge(
                                categoryName: record.categoryName ?? 'General',
                                iconName: record.categoryIcon ?? 'folder',
                              ),
                              const Spacer(),
                              Text(
                                record.recordDate,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            record.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (record.description != null && record.description!.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              record.description!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                height: 1.3,
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          // Wrap (not Row) so a long doctor + facility name flows onto
                          // a second line instead of overflowing the card.
                          Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            children: [
                              if (record.doctorName != null && record.doctorName!.isNotEmpty)
                                _MetaChip(
                                  icon: Icons.person_outline_rounded,
                                  text: record.doctorName!,
                                ),
                              if (record.facilityName != null && record.facilityName!.isNotEmpty)
                                _MetaChip(
                                  icon: Icons.local_hospital_outlined,
                                  text: record.facilityName!,
                                ),
                            ],
                          ),
                          if (record.hasAttachment) ...[
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.attachment_rounded, size: 18),
                              label: Text('Open Attachment (${record.fileType?.toUpperCase() ?? 'FILE'})'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                visualDensity: VisualDensity.compact,
                              ),
                              onPressed: () async {
                                final file = await FileStorageService.instance.resolveFile(record.filePath!);
                                if (await file.exists()) {
                                  if (context.mounted) context.skipNextAppLock();
                                  await OpenFilex.open(file.path);
                                } else if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Attachment file not found in local storage.'),
                                      backgroundColor: AppColors.error,
                                    ),
                                  );
                                }
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Small icon + text label that shrinks with an ellipsis if it is too wide.
class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MetaChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.textMuted),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _InfoTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
