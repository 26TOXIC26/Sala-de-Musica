import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

class TextWithLink extends StatefulWidget {
  const TextWithLink({
    super.key,
    required this.text,
    required this.linkLabel,
    required this.onPressed,
  });

  final String text;

  final String linkLabel;

  final VoidCallback onPressed;

  @override
  State<TextWithLink> createState() => _TextWithLinkState();
}

class _TextWithLinkState extends State<TextWithLink> {
  late final TapGestureRecognizer _tap = TapGestureRecognizer()
    ..onTap = () => widget.onPressed();

  @override
  void dispose() {
    _tap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      textAlign: TextAlign.center,
      TextSpan(
        style: AppText.body12.copyWith(color: AppColors.textSoft),
        children: [
          TextSpan(text: widget.text),
          TextSpan(
            text: widget.linkLabel,
            style: AppText.body12Medium.copyWith(color: AppColors.accentCyan),
            recognizer: _tap,
            mouseCursor: SystemMouseCursors.click,
          ),
        ],
      ),
    );
  }
}
