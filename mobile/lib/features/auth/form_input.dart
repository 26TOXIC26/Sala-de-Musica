import 'package:flutter/widgets.dart';

/// One field of the form: its text, its focus, and its rule.
///
/// We make the controller and the focus node here (and not inside the field),
/// because the page needs them: the page reads the text to check it, and the
/// page hears when the user leaves the field.
class FormInput {
  FormInput(this.rule);

  /// The rule of this field: gets the text, returns the problem as a sentence,
  /// or `null` when the text is fine.
  final String? Function(String text) rule;

  /// Holds the text of the field.
  final controller = TextEditingController();

  /// Tells if the cursor is in the field.
  final focusNode = FocusNode();

  /// `true` after the user has been in the field and left it. Before that, the
  /// field shows no message.
  bool left = false;

  /// A problem that the backend found in this field (for example *This email
  /// is already used*). It stays until the user changes the text, or sends the
  /// form again.
  String? serverError;

  /// Is the text fine now? (Only our own rule: what the backend says is
  /// another thing.)
  bool get isValid => rule(controller.text) == null;

  /// The message to show under the field, or `null` for no message. The word
  /// of the backend comes first.
  String? get message => serverError ?? (left ? rule(controller.text) : null);

  void dispose() {
    controller.dispose();
    focusNode.dispose();
  }
}
