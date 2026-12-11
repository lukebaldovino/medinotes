import 'dart:io';

import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../app_lock/providers/app_lock_provider.dart';
import 'photo_crop_screen.dart';

enum ProfilePhotoAction { gallery, camera, remove }

/// Bottom sheet with Gallery / Camera / Remove options. Returns `null` if dismissed.
Future<ProfilePhotoAction?> showProfilePhotoOptions(
  BuildContext context, {
  required bool hasPhoto,
}) {
  return showModalBottomSheet<ProfilePhotoAction>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.of(sheetContext).pop(ProfilePhotoAction.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined, color: AppColors.primary),
              title: const Text('Take a Photo'),
              onTap: () => Navigator.of(sheetContext).pop(ProfilePhotoAction.camera),
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                title: const Text(
                  'Remove Photo',
                  style: TextStyle(color: AppColors.error),
                ),
                onTap: () => Navigator.of(sheetContext).pop(ProfilePhotoAction.remove),
              ),
          ],
        ),
      );
    },
  );
}

/// Picks a photo from [source], then opens the crop screen.
/// Returns the cropped square image, or `null` if the user cancelled either step.
Future<File?> pickAndCropProfilePhoto(BuildContext context, ImageSource source) async {
  context.skipNextAppLock();
  try {
    // Picked larger than the final 512 px so zooming in while cropping stays sharp.
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 92,
      preferredCameraDevice: CameraDevice.front,
    );
    if (picked == null || !context.mounted) return null;
    return await PhotoCropScreen.open(context, File(picked.path));
  } on PlatformException catch (e) {
    if (context.mounted) {
      final isDenied = e.code == 'camera_access_denied';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isDenied
                ? 'Camera access denied. Allow camera permission in system settings, or choose a photo from the gallery.'
                : 'Failed to select photo: ${e.message ?? e.code}',
          ),
          backgroundColor: AppColors.warning,
        ),
      );
    }
    return null;
  }
}
