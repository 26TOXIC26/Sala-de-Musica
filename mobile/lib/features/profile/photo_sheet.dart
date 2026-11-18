import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_bottom_sheet.dart';

enum PhotoChoice { gallery, camera, remove }

Future<PhotoChoice?> showPhotoSheet(
  BuildContext context, {
  required bool hasPhoto,
  bool canTakePhoto = !kIsWeb,
}) {
  return showAppBottomSheet<PhotoChoice>(
    context: context,
    builder: (context) =>
        PhotoSheet(hasPhoto: hasPhoto, canTakePhoto: canTakePhoto),
  );
}

class PhotoSheet extends StatelessWidget {
  const PhotoSheet({
    super.key,
    required this.hasPhoto,
    required this.canTakePhoto,
  });

  final bool hasPhoto;
  final bool canTakePhoto;

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: 'Profile photo',
      minHeight: 280,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Choice(
            iconAsset: 'assets/icons/image_20.svg',
            label: canTakePhoto ? 'Choose from gallery' : 'Choose a photo',
            choice: PhotoChoice.gallery,
          ),
          if (canTakePhoto) ...const [
            SizedBox(height: 12),
            _Choice(
              iconAsset: 'assets/icons/camera_20.svg',
              label: 'Take a photo',
              choice: PhotoChoice.camera,
            ),
          ],
          if (hasPhoto) ...const [
            SizedBox(height: 12),
            _Choice(
              iconAsset: 'assets/icons/trash_20.svg',
              label: 'Remove photo',
              choice: PhotoChoice.remove,
              isRemove: true,
            ),
          ],
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.iconAsset,
    required this.label,
    required this.choice,
    this.isRemove = false,
  });

  final String iconAsset;
  final String label;
  final PhotoChoice choice;

  final bool isRemove;

  @override
  Widget build(BuildContext context) {
    final color = isRemove ? AppColors.textError : AppColors.textSoft;
    void choose() => Navigator.of(context).pop(choice);
    return Semantics(
      container: true,
      button: true,
      label: label,
      onTap: choose,
      child: ExcludeSemantics(
        child: Material(
          color: AppColors.surfaceTextField,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: choose,
            child: SizedBox(
              height: 56,
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  SvgPicture.asset(
                    iconAsset,
                    width: 20,
                    height: 20,
                    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      label,
                      style: AppText.body14Medium.copyWith(
                        color: isRemove ? AppColors.textError : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
