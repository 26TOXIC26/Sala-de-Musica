import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/status_pill.dart';

/// The "Security" card of the Settings page.
///
/// Figma: "Security" (`17:49359`): the row *Change password* with an arrow, and
/// the green pill *Email verified*. A user who is logged in always has a verified
/// email (the backend does not let anyone else in), so the pill is always true.
class SecurityCard extends StatelessWidget {
  const SecurityCard({super.key, this.onChangePassword});

  /// What a tap on the row *Change password* does.
  final VoidCallback? onChangePassword;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        // As high as its content (a card does not fill the page).
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Security', style: AppText.title18),
          // The row is 22 pixels high in Figma, 16 under the title. A finger
          // needs more, so the part that reacts to a tap is 44 pixels high: the
          // 11 pixels above and below it are taken from the 16 pixels of space,
          // so the text stays where Figma puts it.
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
