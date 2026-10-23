import 'package:flutter/material.dart';

import '../../core/validation/field_rules.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/primary_button.dart';

/// Opens the *Add genre* sheet over the Edit profile page. It gives back the name
/// of the new genre (without the spaces around it), or `null` when the user
/// closed the sheet. [existing] are the genres that the user has already.
Future<String?> showAddGenreSheet(
  BuildContext context, {
  required List<String> existing,
}) {
  return showAppBottomSheet<String>(
    context: context,
    builder: (context) => AddGenreSheet(existing: existing),
  );
}

/// The *Add genre* sheet: one field for the name of a genre that is not in the
/// suggestions, and a button.
///
/// Figma draws only the dashed button *+ Add genre* (no sheet, no field). The app
/// uses the sheet of the Change password page (the same frame), with the same
/// look for the field and the button:
///
/// - The big button is pale until the name is fine (see [genreNameError]: it is
///   written, 30 characters at most, and the user does not have it yet).
/// - A problem shows under the field as soon as the user has written something
///   (there is no need to leave the field first: the sheet has one field only).
/// - The button, or the *done* key, closes the sheet with the name.
class AddGenreSheet extends StatefulWidget {
  const AddGenreSheet({super.key, required this.existing});

  /// The genres that the user has already.
  final List<String> existing;

  @override
  State<AddGenreSheet> createState() => _AddGenreSheetState();
}

class _AddGenreSheetState extends State<AddGenreSheet> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? get _problem => genreNameError(_name.text, widget.existing);

  void _add() {
    if (_problem != null) return;
    Navigator.of(context).pop(_name.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: 'Add genre',
      // A small sheet: it is as high as its content needs.
      minHeight: 330,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _name,
            label: 'Genre name',
            hintText: 'Deep House',
            // Nothing is said about an empty field: the user has not started.
            errorText: _name.text.isEmpty ? null : _problem,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _add(),
          ),
          const SizedBox(height: 28),
          PrimaryButton(
            label: 'Add genre',
            onPressed: _problem == null ? _add : null,
          ),
        ],
      ),
    );
  }
}
