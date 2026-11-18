import 'package:flutter/widgets.dart';

class FormInput {
  FormInput(this.rule);

  final String? Function(String text) rule;

  final controller = TextEditingController();

  final focusNode = FocusNode();

  bool left = false;

  String? serverError;

  bool get isValid => rule(controller.text) == null;

  String? get message => serverError ?? (left ? rule(controller.text) : null);

  void dispose() {
    controller.dispose();
    focusNode.dispose();
  }
}
