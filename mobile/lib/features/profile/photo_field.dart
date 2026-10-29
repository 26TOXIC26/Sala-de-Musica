import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The field *Profile photo* of the Edit profile page: it looks like the text fields under
/// it (a small label, and a box of 48 with round corners; 72 high in all), but it is a
/// button. A tap opens the *Profile photo* sheet.
///
/// It takes the place that the field *Avatar link* had (Figma `17:48887`): a user cannot be
/// asked to find a web address for a picture, so the page asks for the photo itself. The
/// box has a camera, [status] (what will happen: *Change photo*, *Add a photo*, *New photo
/// selected*, *Photo will be removed*) and a chevron. While the page saves ([onPressed] is
/// `null`) the whole field is pale (40%), like the other fields.
class PhotoField extends StatelessWidget {
  const PhotoField({super.key, required this.status, required this.onPressed});

  /// What the field says in its box.
  final String status;

  /// What a tap does. `null` turns the field off.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.4 : 1,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The label of the other fields: Body/12/Medium — 18, soft color, 6 above the box.
          ExcludeSemantics(
            child: Text(
              'Profile photo',
              style: AppText.body12Medium.copyWith(color: AppColors.textSoft),
            ),
          ),
          const SizedBox(height: 6),
          // One button for a screen reader: the label (with the status) and the tap are here,
          // and what is drawn under it is hidden from the reader.
          Semantics(
            container: true,
            button: true,
            enabled: onPressed != null,
            label: 'Profile photo, $status',
            onTap: onPressed,
            child: ExcludeSemantics(
              child: Material(
                color: AppColors.surfaceTextField,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onPressed,
                  child: SizedBox(
                    height: 48,
                    child: Row(
                      children: [
                        const SizedBox(width: 16),
                        SvgPicture.asset(
                          'assets/icons/camera_20.svg',
                          width: 18,
                          height: 18,
                          colorFilter: const ColorFilter.mode(
                            AppColors.textSoft,
                            BlendMode.srcIn,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            status,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body14,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 8, right: 14),
                          child: SvgPicture.asset(
                            'assets/icons/chevron_right.svg',
                            width: 16,
                            height: 16,
                            colorFilter: const ColorFilter.mode(
                              AppColors.textSoft,
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
