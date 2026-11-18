import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/status_pill.dart';

class SecurityCard extends StatelessWidget {
  const SecurityCard({super.key, this.onChangePassword});

  final VoidCallback? onChangePassword;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Security', style: AppText.title18),
          const SizedBox(height: 5),
          InkWell(
            onTap: onChangePassword,
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 44,
              child: Row(
                children: [
                  Expanded(
                    child: Text('Change password', style: AppText.body14),
                  ),
                  const SizedBox(width: 8),
                  SvgPicture.asset(
                    'assets/icons/chevron_right.svg',
                    width: 18,
                    height: 18,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 5),
          Align(
            alignment: Alignment.centerLeft,
            child: StatusPill.success(text: 'Email verified'),
          ),
        ],
      ),
    );
  }
}
