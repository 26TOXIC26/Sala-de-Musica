import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/empty_state.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The numbers come from the Empty state component of Figma (`17:49185`, variant
// *No friends yet*): 350 x 336 with a badge of 96 at 44 from the top, the title 20
// under it, the sentence 10 under the title, and the button 20 under the sentence.

Widget _page({String? actionLabel = 'Find people', VoidCallback? onAction}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 350,
          child: EmptyState(
            iconAsset: 'assets/icons/users_40.svg',
            title: 'No friends yet',
            message: 'Find people who like the same music.',
            actionLabel: actionLabel,
            onAction: actionLabel == null ? null : (onAction ?? () {}),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the whole is 350 x 336, with 44 above and 44 under', (
    tester,
  ) async {
    await tester.pumpWidget(_page());

    expect(tester.getSize(find.byType(EmptyState)), const Size(350, 336));
  });

  testWidgets('the badge is a round 96 in the middle, in the chip color, with '
      'the icon of 40 in cyan', (tester) async {
    await tester.pumpWidget(_page());

    final icon = find.byType(SvgPicture);
    expect(tester.getRect(icon), const Rect.fromLTWH(155 + 0, 72, 40, 40));
    final badge = tester.getRect(
      find.ancestor(of: icon, matching: find.byType(SizedBox)).first,
    );
    expect(badge, const Rect.fromLTWH(127, 44, 96, 96));
    final box = tester.widget<DecoratedBox>(
      find.ancestor(of: icon, matching: find.byType(DecoratedBox)).first,
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, AppColors.surfaceChip);
    expect(decoration.shape, BoxShape.circle);
    final picture = tester.widget<SvgPicture>(icon);
    expect(
      picture.bytesLoader.toString(),
      contains('assets/icons/users_40.svg'),
    );
    expect(
      picture.colorFilter,
      const ColorFilter.mode(AppColors.accentCyan, BlendMode.srcIn),
    );
  });

  testWidgets('the title is 20 under the badge: Title/22, centered', (
    tester,
  ) async {
    await tester.pumpWidget(_page());

    final title = tester.getRect(find.text('No friends yet'));
    expect(title.top, 160);
    expect(title.height, 28);
    expect(title.center.dx, 175);
    final style = tester.widget<Text>(find.text('No friends yet'));
    expect(style.textAlign, TextAlign.center);
    expect(style.style!.fontSize, 22);
    expect(style.style!.color, AppColors.textPrimary);
  });

  testWidgets('the sentence is 10 under the title: Body/14, soft, centered', (
    tester,
  ) async {
    await tester.pumpWidget(_page());

    final message = tester.getRect(
      find.text('Find people who like the same music.'),
    );
    expect(message.top, 198);
    expect(message.height, 22);
    expect(message.center.dx, 175);
    final text = tester.widget<Text>(
      find.text('Find people who like the same music.'),
    );
    expect(text.textAlign, TextAlign.center);
    expect(text.style!.fontSize, 14);
    expect(text.style!.color, AppColors.textSoft);
  });

  testWidgets('the button is 20 under the sentence, all the width, 52 high', (
    tester,
  ) async {
    await tester.pumpWidget(_page());

    expect(
      tester.getRect(find.byType(PrimaryButton)),
      const Rect.fromLTWH(0, 240, 350, 52),
    );
    expect(find.text('Find people'), findsOneWidget);
  });

  testWidgets('a tap on the button calls onAction', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_page(onAction: () => taps++));

    await tester.tap(find.byType(PrimaryButton));

    expect(taps, 1);
  });

  testWidgets('without a button label there is no button and no space for it', (
    tester,
  ) async {
    await tester.pumpWidget(_page(actionLabel: null));

    expect(find.byType(PrimaryButton), findsNothing);
    // 44 + 96 + 20 + 28 + 10 + 22 + 44.
    expect(tester.getSize(find.byType(EmptyState)).height, 264);
  });

  testWidgets('a long sentence goes on 2 lines and the whole grows', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 350,
              child: EmptyState(
                iconAsset: 'assets/icons/users_40.svg',
                title: 'No friends yet',
                message:
                    'Find people who like the same music, and add them as '
                    'friends to see what they share with you.',
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(EmptyState)).height, greaterThan(264));
  });
}
