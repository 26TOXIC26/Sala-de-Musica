import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The look of a small link that is a button: *Forgot password?*, *Resend
/// email*, *Use a different email*.
///
/// Figma: Body/12/Medium — 18 in cyan. There is no space around the text (the
/// button is exactly as high as its text, 18 pixels), and it is as wide as its
/// text. When the link cannot be used (`onPressed: null`) it is pale (40%), like
/// the other disabled things.
///
/// ```dart
/// TextButton(onPressed: _forgot, style: linkButtonStyle, child: Text('Forgot password?'))
/// ```
final ButtonStyle linkButtonStyle = TextButton.styleFrom(
  foregroundColor: AppColors.accentCyan,
  disabledForegroundColor: AppColors.accentCyan.withValues(alpha: 0.4),
  textStyle: AppText.body12Medium,
  padding: EdgeInsets.zero,
  minimumSize: Size.zero,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  splashFactory: NoSplash.splashFactory,
  visualDensity: VisualDensity.standard,
);
