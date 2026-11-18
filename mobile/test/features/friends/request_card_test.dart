import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/data/person.dart';
import 'package:app/features/friends/request_card.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

import 'package:app/shared/widgets/premium_ring.dart';

// The card of a request of Figma (`17:49050`): 350 wide, the card color with corners of
// 12, 16 inside; the person (44 high), and 16 under it the buttons (32 high).

Widget _page({
  Widget? actions,
  Person? person,
  String subtitle = '2h ago',
  VoidCallback? onTap,
}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 350,
          child: RequestCard(
            person: person ?? const Person(id: 'u', name: 'Elena Rostova'),
            subtitle: subtitle,
            actions: actions,
            onTap: onTap,
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('with buttons the card is 350 x 124', (tester) async {
    await tester.pumpWidget(_page(actions: const SizedBox(height: 32)));

    expect(tester.getSize(find.byType(RequestCard)), const Size(350, 124));
  });

  testWidgets('without buttons the card is 76 high (16 + 44 + 16)', (
    tester,
  ) async {
    await tester.pumpWidget(_page());

    expect(tester.getSize(find.byType(RequestCard)), const Size(350, 76));
  });

  testWidgets('the card color and corners of 12, and no shadow (Figma has none '
      'here)', (tester) async {
    await tester.pumpWidget(_page());

    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(RequestCard),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, AppColors.surfaceCard);
    expect(decoration.borderRadius, BorderRadius.circular(12));
    expect(decoration.boxShadow, isNull);
  });

  testWidgets('the picture is 44 at (16, 16), the name and the small line are '
      '12 after it, 2 apart', (tester) async {
    await tester.pumpWidget(_page());

    expect(
      tester.getRect(find.byType(AppAvatar)),
      const Rect.fromLTWH(16, 16, 44, 44),
    );
    final name = tester.getRect(find.text('Elena Rostova'));
    expect(name.left, 72);
    expect(name.top, 17);
    expect(name.height, 22);
    final line = tester.getRect(find.text('2h ago'));
    expect(line.left, 72);
    expect(line.top, 41);
    expect(line.height, 18);
  });

  testWidgets('the name is Semi Bold 14, the small line Regular 12 in the soft '
      'color', (tester) async {
    await tester.pumpWidget(_page());

    final name = tester.widget<Text>(find.text('Elena Rostova')).style!;
    expect(name.fontSize, 14);
    expect(name.fontWeight, FontWeight.w600);
    expect(name.color, AppColors.textPrimary);
    final line = tester.widget<Text>(find.text('2h ago')).style!;
    expect(line.fontSize, 12);
    expect(line.fontWeight, FontWeight.w400);
    expect(line.color, AppColors.textSoft);
  });

  testWidgets('the buttons are 16 under the person, at the left edge', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(actions: const SizedBox(key: Key('buttons'), height: 32)),
    );

    expect(
      tester.getRect(find.byKey(const Key('buttons'))),
      const Rect.fromLTWH(16, 76, 318, 32),
    );
  });

  testWidgets('a person with an address has the picture, a person without one '
      'has the person icon', (tester) async {
    await tester.pumpWidget(
      _page(
        person: const Person(
          id: 'u',
          name: 'Ann',
          avatarUrl: 'https://x.test/a.png',
        ),
      ),
    );
    expect(
      (tester.widget<AppAvatar>(find.byType(AppAvatar)).image! as NetworkImage)
          .url,
      'https://x.test/a.png',
    );

    await tester.pumpWidget(_page());
    expect(tester.widget<AppAvatar>(find.byType(AppAvatar)).image, isNull);
  });

  testWidgets('a long name ends with "…" and does not overflow', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(
        person: Person(id: 'u', name: 'A very long name ' * 10),
      ),
    );

    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.textContaining('A very long name'));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
  });

  testWidgets('a screen reader hears one stop: the name and the small line', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_page());

    expect(find.bySemanticsLabel('Elena Rostova, 2h ago'), findsOneWidget);
    handle.dispose();
  });

  group('a tap on the card (it opens the profile of the person)', () {
    testWidgets('calls onTap', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_page(onTap: () => taps++));

      await tester.tap(find.text('Elena Rostova'));
      await tester.pump();

      expect(taps, 1);
    });

    testWidgets('a button of the card keeps its own tap', (tester) async {
      var cardTaps = 0;
      var buttonTaps = 0;
      await tester.pumpWidget(
        _page(
          onTap: () => cardTaps++,
          actions: SizedBox(
            height: 32,
            child: TextButton(
              onPressed: () => buttonTaps++,
              child: const Text('Accept'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Accept'));
      await tester.pump();

      expect(buttonTaps, 1);
      expect(cardTaps, 0);
    });

    testWidgets('without onTap nothing happens, and the card is not a '
        'button for a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_page());

      await tester.tap(find.text('Elena Rostova'));
      await tester.pump();

      expect(
        tester.getSemantics(find.bySemanticsLabel('Elena Rostova, 2h ago')),
        isNot(isSemantics(isButton: true)),
      );
      handle.dispose();
    });

    testWidgets('with onTap the card is a button for a screen reader', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_page(onTap: () {}));

      expect(
        tester.getSemantics(find.bySemanticsLabel('Elena Rostova, 2h ago')),
        isSemantics(
          label: 'Elena Rostova, 2h ago',
          isButton: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('the card is still 76 high (the tap adds no space)', (
      tester,
    ) async {
      await tester.pumpWidget(_page(onTap: () {}));

      expect(tester.getSize(find.byType(RequestCard)), const Size(350, 76));
    });
  });

  testWidgets(
    'the picture of a Premium person has the ring of the primary color (bonus VI.3)',
    (tester) async {
      await tester.pumpWidget(
        _page(
          person: const Person(id: 'u', name: 'Elena', premium: true),
        ),
      );

      expect(find.byType(PremiumRing), findsOneWidget);
      expect(tester.getSize(find.byType(AppAvatar)), const Size(44, 44));
    },
  );

  testWidgets('a Free person has no ring', (tester) async {
    await tester.pumpWidget(_page());

    expect(find.byType(PremiumRing), findsNothing);
  });
}
