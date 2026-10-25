import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_text_field.dart';

/// The first block of the Create Room form: the heading *Room Identity*, the title of
/// the session, and its description.
///
/// Figma: `1:1111`. The heading is 24 high (a waveform of 15 x 16.7, 8, then Plus
/// Jakarta Sans SemiBold 18, a line of 24, tracking -0.45). The two fields are 16 under
/// what is above: the title is a box of 48 with a small pencil on the right, the
/// description a box of 72 (two lines, 14 around the text) that grows with the text.
/// The labels are 6 above the boxes.
///
/// **Not drawn:** *Visual Persona & Sleeve* (the covers and *Upload Custom*): an event
/// has no picture in the backend (plan 5.4, gap G12).
class RoomIdentitySection extends StatelessWidget {
  const RoomIdentitySection({
    super.key,
    required this.titleController,
    required this.descriptionController,
    this.onChanged,
  });

  /// The text of the title (`title` of `POST events/`: 200 letters at most).
  final TextEditingController titleController;

  /// The text of the description (`description`).
  final TextEditingController descriptionController;

  /// Called when the user changes the title or the description.
  final VoidCallback? onChanged;

  /// The longest title that the backend accepts.
  static const int maxTitleLength = 200;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Heading(),
        const SizedBox(height: 16),
        AppTextField(
          controller: titleController,
          label: 'Session Title',
          hintText: 'Name your room',
          dense: true,
          trailingIconAsset: 'assets/icons/pencil_14.svg',
          maxLength: maxTitleLength,
          textInputAction: TextInputAction.next,
          onChanged: (_) => onChanged?.call(),
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: descriptionController,
          label: 'Atmosphere & Queue Etiquette',
          hintText: 'The vibe of the night and the rules of the queue',
          dense: true,
          minLines: 2,
          maxLines: 6,
          onChanged: (_) => onChanged?.call(),
        ),
      ],
    );
  }
}

/// *Room Identity* with the waveform before it.
class _Heading extends StatelessWidget {
  const _Heading();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: Row(
        children: [
          SvgPicture.asset(
            'assets/icons/waveform_17.svg',
            width: 15,
            height: 16.6667,
            colorFilter: const ColorFilter.mode(
              AppColors.actionPrimary,
              BlendMode.srcIn,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Room Identity',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.title18.copyWith(
                height: 24 / 18,
                letterSpacing: -0.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
