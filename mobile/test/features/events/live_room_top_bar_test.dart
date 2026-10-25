import 'dart:ui';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/data/my_profile.dart';
import 'package:app/data/my_profile_controller.dart';
import 'package:app/features/events/live_room_top_bar.dart';
import 'package:app/features/profile/my_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The top bar of the live room (mini phase 4.13). The numbers come from the Figma frame
// "Live Room Session & Live Voting" (`1:1355`), header `1:1558`, 390 x 64.

class _FakeProfile extends MyProfileController {
  @override
  Future<MyProfile> build() async => const MyProfile(
    id: '1',
    email: 'alice@42.fr',
    displayName: 'Alice Wonder',
  );
}

Widget _bar({VoidCallback? onBack, String title = 'Live Room Session'}) {
  return ProviderScope(
    overrides: [myProfileProvider.overrideWith(_FakeProfile.new)],
    child: MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 390,
            child: LiveRoomTopBar(title: title, onBack: onBack ?? () {}),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('is 390 wide and 64 high', (tester) async {
    await tester.pumpWidget(_bar());

    expect(
      tester.getRect(find.byType(LiveRoomTopBar)),
      const Rect.fromLTWH(0, 0, 390, 64),
    );
  });

  testWidgets(
    'the arrow is in an area of 44 that starts 12 from the edge, 10 from '
    'the top; the arrow is 11.8 x 20 in the soft color',
    (tester) async {
      await tester.pumpWidget(_bar());

      final area = tester.getRect(find.byTooltip('Back'));
      expect(area, const Rect.fromLTWH(12, 10, 44, 44));
      final arrow = iconNamed('chevron_left_20.svg');
      expectSize(tester, arrow, 11.775, 20);
      expect(tester.getCenter(arrow), area.center);
      expect(
        iconColor(tester, 'chevron_left_20.svg'),
        const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
      );
    },
  );

  testWidgets('a tap on the arrow calls onBack', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_bar(onBack: () => taps++));

    await tester.tap(find.byTooltip('Back'));

    expect(taps, 1);
  });

  testWidgets(
    'the title is in the middle between the arrow and the picture: from '
    '64 to 330, Plus Jakarta SemiBold 18, a line of 24, tracking -0.45',
    (tester) async {
      await tester.pumpWidget(_bar());

      final rect = tester.getRect(find.text('Live Room Session'));
      expect(rect.left, 64);
      expect(rect.right, 330);
      expect(rect.top, 20);
      expect(rect.height, 24);
      final style = styleOf(tester, 'Live Room Session');
      expect(style.fontFamily, AppText.titleFont);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.fontSize, 18);
      expect(style.height, closeTo(24 / 18, 0.001));
      expect(style.letterSpacing, -0.45);
      expect(style.color, AppColors.textPrimary);
      expect(
        tester.widget<Text>(find.text('Live Room Session')).textAlign,
        TextAlign.center,
      );
    },
  );

  testWidgets('there is no line MUSIC ROOM above the title', (tester) async {
    await tester.pumpWidget(_bar());

    expect(find.text('MUSIC ROOM'), findsNothing);
  });

  testWidgets('a long title stays on one line with three dots', (tester) async {
    await tester.pumpWidget(_bar(title: 'A very long name of a room ' * 5));

    final text = tester.widget<Text>(find.textContaining('A very long name'));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(tester.getRect(find.textContaining('A very long name')).height, 24);
  });

  testWidgets(
    'the picture of the user is 32, 20 from the right edge, 16 from the '
    'top',
    (tester) async {
      await tester.pumpWidget(_bar());
      await tester.pump();

      expect(
        tester.getRect(find.byType(MyAvatar)),
        const Rect.fromLTWH(338, 16, 32, 32),
      );
    },
  );

  testWidgets('has the page color at 85 percent over a blur of 12', (
    tester,
  ) async {
    await tester.pumpWidget(_bar());

    final filter = tester.widget<BackdropFilter>(find.byType(BackdropFilter));
    expect(filter.filter, ImageFilter.blur(sigmaX: 12, sigmaY: 12));
    final color = tester.widget<ColoredBox>(
      find
          .descendant(
            of: find.byType(BackdropFilter),
            matching: find.byType(ColoredBox),
          )
          .first,
    );
    expect(color.color, AppColors.backgroundPage.withValues(alpha: 0.85));
  });

  testWidgets('has the light shadow under it', (tester) async {
    await tester.pumpWidget(_bar());

    final decoration = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .firstWhere((d) => d.boxShadow != null);
    final shadow = decoration.boxShadow!.single;
    final expected = AppShadows.liveHeader.single;
    expect(shadow.offset, expected.offset);
    expect(shadow.blurRadius, expected.blurRadius);
    expect(shadow.color, expected.color);
  });

  testWidgets(
    'goes under the notch of a phone: 64 more at the top of a phone with a '
    'notch of 40',
    (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(padding: EdgeInsets.only(top: 40)),
          child: _bar(),
        ),
      );

      expect(tester.getSize(find.byType(LiveRoomTopBar)).height, 104);
      expect(tester.getRect(find.byTooltip('Back')).top, 50);
    },
  );

  testWidgets(
    'the home bar of a phone does not make the bar higher (it is only the '
    'top that is free)',
    (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(padding: EdgeInsets.only(bottom: 34)),
          child: _bar(),
        ),
      );

      expect(tester.getSize(find.byType(LiveRoomTopBar)).height, 64);
    },
  );

  testWidgets('with no title it says Live Room Session', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [myProfileProvider.overrideWith(_FakeProfile.new)],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(body: LiveRoomTopBar(onBack: () {})),
        ),
      ),
    );

    expect(find.text('Live Room Session'), findsOneWidget);
  });
}
