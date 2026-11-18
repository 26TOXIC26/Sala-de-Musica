import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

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
