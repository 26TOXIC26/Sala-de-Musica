import 'package:flutter/material.dart';

import '../../shared/widgets/app_text_field.dart';
import 'room_section_heading.dart';

class RoomIdentitySection extends StatelessWidget {
  const RoomIdentitySection({
    super.key,
    required this.titleController,
    required this.descriptionController,
    this.onChanged,
    this.titleProblem,
  });

  final TextEditingController titleController;

  final TextEditingController descriptionController;

  final VoidCallback? onChanged;

  final String? titleProblem;

  static const int maxTitleLength = 200;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const RoomSectionHeading(
          iconAsset: 'assets/icons/waveform_17.svg',
          iconSize: Size(15, 16.6667),
          title: 'Room Identity',
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: titleController,
          label: 'Session Title',
          hintText: 'Name your room',
          dense: true,
          trailingIconAsset: 'assets/icons/pencil_14.svg',
          maxLength: maxTitleLength,
          errorText: titleProblem,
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
