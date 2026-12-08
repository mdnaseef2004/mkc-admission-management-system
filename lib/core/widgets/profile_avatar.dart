import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'avatar_picker.dart';

/// Displays an admin's circular profile picture with initials fallback and an
/// optional camera badge overlay when editable.
class ProfileAvatar extends StatelessWidget {
  final double radius;
  final String displayName;
  final Uint8List? imageBytes;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool editable;
  final VoidCallback? onTap;

  const ProfileAvatar({
    super.key,
    required this.radius,
    required this.displayName,
    this.imageBytes,
    this.backgroundColor = AppColors.admissionYellowSoft,
    this.foregroundColor = AppColors.admissionYellowDark,
    this.editable = false,
    this.onTap,
  });

  String _initials() {
    final parts = displayName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'MK';
    return parts.take(2).map((w) => w[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final diameter = radius * 2;

    Widget avatar = Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: backgroundColor,
        border: Border.all(
          color: imageBytes != null
              ? AppColors.royalBlue.withValues(alpha: 0.28)
              : Colors.transparent,
          width: 2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: imageBytes != null && imageBytes!.isNotEmpty
          ? Image.memory(
              imageBytes!,
              width: diameter,
              height: diameter,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _InitialsLabel(
                initials: _initials(),
                radius: radius,
                color: foregroundColor,
              ),
            )
          : _InitialsLabel(
              initials: _initials(),
              radius: radius,
              color: foregroundColor,
            ),
    );

    if (!editable && onTap == null) {
      return avatar;
    }

    final badgeSize = (radius * 0.62).clamp(22.0, 30.0);

    return Tooltip(
      message: imageBytes == null ? 'Add profile picture' : 'Change profile picture',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              avatar,
              if (editable)
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: badgeSize,
                    height: badgeSize,
                    decoration: BoxDecoration(
                      color: AppColors.royalBlue,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark ? AppColors.darkSurface : Colors.white,
                        width: 2.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.deepNavy.withValues(alpha: 0.16),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.camera_alt_rounded,
                      size: badgeSize * 0.52,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InitialsLabel extends StatelessWidget {
  final String initials;
  final double radius;
  final Color color;

  const _InitialsLabel({
    required this.initials,
    required this.radius,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        initials,
        style: AppTypography.bold(
          size: (radius * 0.54).clamp(11.0, 24.0),
          color: color,
        ),
      ),
    );
  }
}

/// Opens a bottom sheet letting the admin choose, capture (on mobile), or remove their avatar.
Future<void> showProfilePictureSheet({
  required BuildContext context,
  required String displayName,
  required Uint8List? currentBytes,
  Color backgroundColor = AppColors.admissionYellowSoft,
  Color foregroundColor = AppColors.admissionYellowDark,
  required ValueChanged<Uint8List?> onSelected,
}) async {
  final isMobileNative = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: Theme.of(context).brightness == Brightness.dark
        ? AppColors.darkSurface
        : Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) {
      final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
      final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
      final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

      Future<void> pickFrom({bool fromCamera = false}) async {
        try {
          final bytes = await pickProfileImageBytes(fromCamera: fromCamera);
          if (bytes == null || bytes.isEmpty) return;
          if (bytes.lengthInBytes > 5 * 1024 * 1024) {
            if (sheetCtx.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Please choose an image smaller than 5 MB.')),
              );
            }
            return;
          }
          onSelected(bytes);
          if (sheetCtx.mounted) {
            Navigator.of(sheetCtx).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Profile picture updated')),
            );
          }
        } catch (err) {
          if (sheetCtx.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Could not load image: $err')),
            );
          }
        }
      }

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ProfileAvatar(
                radius: 40,
                displayName: displayName,
                imageBytes: currentBytes,
                backgroundColor: backgroundColor,
                foregroundColor: foregroundColor,
              ),
              const SizedBox(height: 12),
              Text(
                'Profile Picture',
                style: AppTypography.bold(size: 17, color: primaryText),
              ),
              const SizedBox(height: 2),
              Text(
                'Upload a clear headshot for your MKC admin profile',
                textAlign: TextAlign.center,
                style: AppTypography.regular(size: 12.5, color: secondaryText),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppColors.royalBlue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.photo_library_rounded, color: AppColors.royalBlue),
                ),
                title: Text(
                  currentBytes == null ? 'Choose Photo' : 'Upload New Photo',
                  style: AppTypography.semiBold(size: 14, color: primaryText),
                ),
                subtitle: Text(
                  'JPG, PNG or WebP (max 5 MB)',
                  style: AppTypography.regular(size: 12, color: secondaryText),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                onTap: () => pickFrom(fromCamera: false),
              ),
              if (isMobileNative)
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.violet.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.photo_camera_rounded, color: AppColors.violet),
                  ),
                  title: Text(
                    'Take Photo',
                    style: AppTypography.semiBold(size: 14, color: primaryText),
                  ),
                  subtitle: Text(
                    'Use device camera',
                    style: AppTypography.regular(size: 12, color: secondaryText),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  onTap: () => pickFrom(fromCamera: true),
                ),
              if (currentBytes != null && currentBytes.isNotEmpty) ...[
                const SizedBox(height: 4),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.statusDenied.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.statusDenied,
                    ),
                  ),
                  title: Text(
                    'Remove Current Photo',
                    style: AppTypography.semiBold(size: 14, color: AppColors.statusDenied),
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  onTap: () {
                    onSelected(null);
                    Navigator.of(sheetCtx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Profile picture removed')),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
