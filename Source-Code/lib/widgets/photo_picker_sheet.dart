import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../providers/keykeeper_controller.dart';
import '../services/photo_storage_service.dart';
import 'common_widgets.dart';

/// Shows a clean Material 3 sheet asking the user to take a photo or select from gallery.
/// Automatically copies the image into KeyKeeper's private app storage and returns the filename.
Future<String?> showPrivatePhotoPickerSheet(
  BuildContext context,
  KeyKeeperController controller, {
  String title = 'Add photo',
  String subtitle = 'Saved privately inside KeyKeeper (never uploaded).',
  bool allowRemove = false,
  VoidCallback? onRemove,
}) async {
  final choice = await showModalBottomSheet<_PhotoAction>(
    context: context,
    builder: (ctx) {
      final colors = Theme.of(ctx).colorScheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.lock_outline_rounded, size: 14, color: colors.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      subtitle,
                      style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _PickerOptionTile(
                icon: Icons.camera_alt_rounded,
                title: 'Take Photo',
                subtitle: 'Use camera to capture this storage or item',
                onTap: () => Navigator.of(ctx).pop(_PhotoAction.camera),
              ),
              const SizedBox(height: 10),
              _PickerOptionTile(
                icon: Icons.photo_library_rounded,
                title: 'Choose from Gallery',
                subtitle: 'Import an existing photo into private storage',
                onTap: () => Navigator.of(ctx).pop(_PhotoAction.gallery),
              ),
              if (allowRemove && onRemove != null) ...[
                const SizedBox(height: 10),
                _PickerOptionTile(
                  icon: Icons.delete_outline_rounded,
                  title: 'Remove current photo',
                  subtitle: 'Delete this photo from KeyKeeper storage',
                  destructive: true,
                  onTap: () => Navigator.of(ctx).pop(_PhotoAction.remove),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );

  if (choice == null || !context.mounted) return null;
  if (choice == _PhotoAction.remove) {
    onRemove?.call();
    return null;
  }

  final source = choice == _PhotoAction.camera ? ImageSource.camera : ImageSource.gallery;
  try {
    return await controller.pickAndSavePrivatePhoto(source);
  } on PhotoStorageException catch (e) {
    if (context.mounted) {
      AppSnackBar.show(context, e.message, isError: true);
    }
    return null;
  } catch (e) {
    if (context.mounted) {
      AppSnackBar.show(context, 'Could not load photo: $e', isError: true);
    }
    return null;
  }
}

enum _PhotoAction { camera, gallery, remove }

class _PickerOptionTile extends StatelessWidget {
  const _PickerOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tint = destructive ? colors.error : colors.primary;
    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: tint),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: destructive ? colors.error : colors.onSurface,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
