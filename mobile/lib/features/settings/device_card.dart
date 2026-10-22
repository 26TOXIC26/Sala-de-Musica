import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_card.dart';

/// The "This device" card of the Settings page.
///
/// Figma: "This device" (`17:49367`): three rows (label on the left, value on the
/// right) and a note. The app sends these three values with every call (see 2.6
/// of `plan.md`), and the backend writes them in its log.
class ThisDeviceCard extends StatelessWidget {
  const ThisDeviceCard({
    super.key,
    required this.platform,
    required this.device,
    required this.appVersion,
  });

  /// `Android`, `iOS`, `Web`...
  final String platform;

  /// The model of the phone, or the browser.
  final String device;

  /// The version of the app.
  final String appVersion;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        // As high as its content (a card does not fill the page).
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('This device', style: AppText.title18),
          const SizedBox(height: 16),
          _InfoRow(label: 'Platform', value: platform),
          const SizedBox(height: 16),
          _InfoRow(label: 'Device', value: device),
          const SizedBox(height: 16),
          _InfoRow(label: 'App version', value: appVersion),
          const SizedBox(height: 16),
          Text(
            'We send these with every action so the server can keep a log.',
            style: AppText.body12.copyWith(color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}

/// A label (small, soft) on the left and its value (normal) on the right.
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.body12.copyWith(color: AppColors.textSoft)),
        const SizedBox(width: 12),
        // A long value (a browser name) may need 2 lines: it gets all the room
        // that is left, written against the right edge.
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            // Figma: Inter 14 with an automatic line height, 17 pixels.
            style: AppText.body14.copyWith(height: 17 / 14),
          ),
        ),
      ],
    );
  }
}
