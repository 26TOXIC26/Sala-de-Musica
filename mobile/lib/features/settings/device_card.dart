import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_card.dart';

class ThisDeviceCard extends StatelessWidget {
  const ThisDeviceCard({
    super.key,
    required this.platform,
    required this.device,
    required this.appVersion,
  });

  final String platform;

  final String device;

  final String appVersion;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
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
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppText.body14.copyWith(height: 17 / 14),
          ),
        ),
      ],
    );
  }
}
