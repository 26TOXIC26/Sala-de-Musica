import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// A short sentence that ends with a link, in the middle of the page: `Already
/// have an account? Log in`.
///
/// Figma: the "Copy" text at the end of the account pages. The sentence is
/// Body/12/Regular — 18 in the soft color, and the link is Body/12/Medium — 18 in
/// cyan. It is one text, so it can go on two lines on a narrow screen.
///
/// ```dart
/// TextWithLink(
///   text: 'New here? ',
///   linkLabel: 'Create account',
///   onPressed: () => context.go(AppRoutes.register),
/// )
/// ```
class TextWithLink extends StatefulWidget {
  const TextWithLink({
    super.key,
    required this.text,
    required this.linkLabel,
    required this.onPressed,
  });

  /// The sentence. Write the space before the link at its end (`'New here? '`).
  final String text;

  /// The words that are the link.
  final String linkLabel;

  /// What happens when the user taps the link (and only the link).
  final VoidCallback onPressed;

  @override
  State<TextWithLink> createState() => _TextWithLinkState();
}

class _TextWithLinkState extends State<TextWithLink> {
  /// Hears the tap on the link. A text cannot have its own tap, so a "recognizer"
  /// is put on the part of the text that is the link. We made it, so we throw it
  /// away ourselves.
  late final TapGestureRecognizer _tap = TapGestureRecognizer()
    // `widget.onPressed` is read at the time of the tap, so a new callback
    // (after a rebuild) is used at once.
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
            // The hand of the mouse, in a browser.
            mouseCursor: SystemMouseCursors.click,
          ),
        ],
      ),
    );
  }
}
