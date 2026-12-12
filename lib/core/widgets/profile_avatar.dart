import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';
import '../storage/file_storage_service.dart';

/// Circular avatar (patients and doctors) that shows the saved profile photo, an unsaved
/// [previewFile] (e.g. a freshly picked photo), or the person's initials.
class ProfileAvatar extends StatefulWidget {
  /// Relative path of the saved photo (as stored in SQLite).
  final String? imagePath;

  /// A local file to preview before it is saved. Takes priority over [imagePath].
  final File? previewFile;

  final String initials;
  final double radius;
  final Color backgroundColor;
  final Color foregroundColor;

  const ProfileAvatar({
    super.key,
    required this.initials,
    this.imagePath,
    this.previewFile,
    this.radius = 22,
    this.backgroundColor = AppColors.primary,
    this.foregroundColor = Colors.white,
  });

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  Future<File?>? _savedFile;

  @override
  void initState() {
    super.initState();
    _savedFile = _resolveSavedFile();
  }

  @override
  void didUpdateWidget(covariant ProfileAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imagePath != widget.imagePath) {
      _savedFile = _resolveSavedFile();
    }
  }

  Future<File?> _resolveSavedFile() async {
    final path = widget.imagePath;
    if (path == null || path.trim().isEmpty) return null;
    try {
      final file = await FileStorageService.instance.resolveFile(path);
      return await file.exists() ? file : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = widget.previewFile;
    if (preview != null) return _buildPhoto(preview);

    return FutureBuilder<File?>(
      future: _savedFile,
      builder: (context, snapshot) {
        final file = snapshot.data;
        return file != null ? _buildPhoto(file) : _buildInitials();
      },
    );
  }

  Widget _buildPhoto(File file) {
    return CircleAvatar(
      radius: widget.radius,
      backgroundColor: widget.backgroundColor,
      backgroundImage: FileImage(file),
    );
  }

  Widget _buildInitials() {
    return CircleAvatar(
      radius: widget.radius,
      backgroundColor: widget.backgroundColor,
      child: Text(
        widget.initials,
        style: TextStyle(
          fontSize: widget.radius * 0.7,
          fontWeight: FontWeight.bold,
          color: widget.foregroundColor,
        ),
      ),
    );
  }
}
