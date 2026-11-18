import 'package:flutter/material.dart';

import '../../core/validation/field_rules.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/primary_button.dart';

Future<String?> showAddGenreSheet(
  BuildContext context, {
  required List<String> existing,
}) {
  return showAppBottomSheet<String>(
    context: context,
    builder: (context) => AddGenreSheet(existing: existing),
  );
}

class AddGenreSheet extends StatefulWidget {
  const AddGenreSheet({super.key, required this.existing});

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
      minHeight: 330,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _name,
            label: 'Genre name',
            hintText: 'Deep House',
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
