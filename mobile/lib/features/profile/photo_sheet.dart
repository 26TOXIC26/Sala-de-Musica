import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_bottom_sheet.dart';

/// What the user chose in the *Profile photo* sheet.
enum PhotoChoice {
  /// A photo from the gallery of the phone (in Chrome: from the computer).
  gallery,

  /// A new photo made with the camera.
  camera,

  /// No photo at all.
  remove,
}

/// Opens the *Profile photo* sheet over the Edit profile page and gives back what the
/// user chose, or `null` when the sheet was closed.
///
/// [hasPhoto] shows the row *Remove photo* (there is nothing to remove otherwise).
/// [canTakePhoto] shows the row *Take a photo* (a browser has no camera to open: it
/// shows its file chooser for *Choose a photo*).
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

/// The *Profile photo* sheet: up to three rows, 12 apart. A tap on a row closes the
/// sheet with the choice (`Navigator.pop`).
///
/// Figma has no sheet for this. It is the sheet of the other pages (the handle, the top bar
/// with the arrow that closes it) with rows that look like the fields of the form: the
/// field color, corners of 12, 56 high, the icon of 20 at 16 from the edge, and the
/// words (Inter Medium 14). *Remove photo* is in the error color.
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
      // A small sheet: it is as high as its rows need.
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

  /// *Remove photo*: the error color.
  final bool isRemove;

  @override
  Widget build(BuildContext context) {
    final color = isRemove ? AppColors.textError : AppColors.textSoft;
    void choose() => Navigator.of(context).pop(choice);
    // The row is one button for a screen reader: the label and the tap are here, and what
    // is drawn under it is hidden from the reader.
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
