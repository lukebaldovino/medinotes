import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/category_badge.dart';
import '../../../providers/record_provider.dart';
import '../providers/sharing_provider.dart';
import '../widgets/qr_code_dialog.dart';
import 'active_sessions_screen.dart';

class ShareRecordsScreen extends StatefulWidget {
  const ShareRecordsScreen({super.key});

  @override
  State<ShareRecordsScreen> createState() => _ShareRecordsScreenState();
}

class _ShareRecordsScreenState extends State<ShareRecordsScreen> {
  final Set<int> _selectedRecordIds = {};
  Duration _selectedDuration = const Duration(hours: 24);

  final List<Map<String, dynamic>> _durationOptions = [
    {'label': '1 Hour', 'duration': const Duration(hours: 1)},
    {'label': '24 Hours', 'duration': const Duration(hours: 24)},
    {'label': '7 Days', 'duration': const Duration(days: 7)},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RecordProvider>().loadRecords();
    });
  }

  void _toggleRecord(int id) {
    setState(() {
      if (_selectedRecordIds.contains(id)) {
        _selectedRecordIds.remove(id);
      } else {
        _selectedRecordIds.add(id);
      }
    });
  }

  void _selectAll(bool select) {
    final recordProvider = context.read<RecordProvider>();
    setState(() {
      if (select) {
        _selectedRecordIds.addAll(
          recordProvider.records.where((r) => r.id != null).map((r) => r.id!),
        );
      } else {
        _selectedRecordIds.clear();
      }
    });
  }

  Future<void> _generateSharingSession() async {
    if (_selectedRecordIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one record to share.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final sharingProvider = context.read<SharingProvider>();
    // Default patient ID = 1
    final session = await sharingProvider.createSession(
      patientId: 1,
      recordIds: _selectedRecordIds.toList(),
      duration: _selectedDuration,
    );

    if (session != null && mounted) {
      showDialog(
        context: context,
        builder: (_) => QrCodeDisplayDialog(session: session),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final recordProvider = context.watch<RecordProvider>();
    final sharingProvider = context.watch<SharingProvider>();
    final records = recordProvider.records;

    final allSelected = records.isNotEmpty &&
        records.every((r) => r.id != null && _selectedRecordIds.contains(r.id));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Share Medical Records'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Active Sessions',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ActiveSessionsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: recordProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header Info Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.security_rounded,
                          color: AppColors.primary,
                          size: 28,
                        ),
                        SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Patient-Controlled Sharing',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Select records and access duration. Doctors can view authorized records until access expires.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Duration Selector Section
                  const Text(
                    '1. Select Access Duration',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: _durationOptions.map((opt) {
                      final label = opt['label'] as String;
                      final duration = opt['duration'] as Duration;
                      final isSelected = _selectedDuration == duration;

                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4.0),
                          child: ChoiceChip(
                            label: Text(
                              label,
                              style: TextStyle(
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                color: isSelected ? Colors.white : AppColors.textPrimary,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: AppColors.primary,
                            backgroundColor: Colors.white,
                            side: BorderSide(
                              color: isSelected ? AppColors.primary : AppColors.border,
                            ),
                            onSelected: (selected) {
                              if (selected) {
                                setState(() {
                                  _selectedDuration = duration;
                                });
                              }
                            },
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  // Records Selection Section Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '2. Select Medical Records',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      TextButton(
                        onPressed: () => _selectAll(!allSelected),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          visualDensity: VisualDensity.compact,
                        ),
                        child: Text(allSelected ? 'Deselect All' : 'Select All'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (records.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Center(
                        child: Text(
                          'No medical records available to share. Add records first.',
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: records.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final record = records[index];
                        final isChecked =
                            record.id != null && _selectedRecordIds.contains(record.id);

                        return Card(
                          elevation: 1,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: isChecked
                                  ? AppColors.primary.withValues(alpha: 0.6)
                                  : AppColors.border,
                              width: isChecked ? 1.5 : 1.0,
                            ),
                          ),
                          child: CheckboxListTile(
                            value: isChecked,
                            activeColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            onChanged: (val) {
                              if (record.id != null) {
                                _toggleRecord(record.id!);
                              }
                            },
                            title: Text(
                              record.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Row(
                                children: [
                                  CategoryBadge(
                                    categoryName: record.categoryName ?? 'General',
                                    iconName: record.categoryIcon ?? 'folder',
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    record.recordDate,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 28),

                  // Generate Button
                  ElevatedButton.icon(
                    icon: sharingProvider.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.qr_code_rounded),
                    label: Text(
                      'Generate Access Code (${_selectedRecordIds.length} Selected)',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    onPressed: sharingProvider.isLoading ? null : _generateSharingSession,
                  ),
                ],
              ),
            ),
    );
  }
}
