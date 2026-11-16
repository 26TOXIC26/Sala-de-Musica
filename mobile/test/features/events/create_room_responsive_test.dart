import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/events/create_room_footer.dart';
import 'package:app/features/events/create_room_layout.dart';
import 'package:app/features/events/create_room_step_bar.dart';
import 'package:app/features/events/room_identity_section.dart';
import 'package:app/features/events/room_place_card.dart';
import 'package:app/features/events/room_section_heading.dart';
import 'package:app/features/events/room_time_tile.dart';
import 'package:app/features/events/time_and_place_section.dart';
import 'package:app/features/events/voting_rules_section.dart';
import 'package:app/shared/widgets/frosted_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Create Room form on every size of window (bonus VI.1). A phone keeps the Figma
// frame (`create_room_page_test.dart` checks it at 390). A tablet keeps the same
// column in the middle, at most AppLayout.formMaxWidth wide; a big tablet or a
// computer shows two columns (the room and its time | the rules and the button),
// together at most CreateRoomLayout.twoColumnMaxWidth wide. The page is not in the
// tabs: its width is the width of the window.

Future<void> _open(WidgetTester tester, Size size) async {
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  await pumpApp(
    tester,
    location: AppRoutes.createRoom,
    adapter: backend.adapter,
    window: size,
    settleTime: const Duration(milliseconds: 100),
    overrides: [
      clockProvider.overrideWithValue(() => DateTime(2026, 10, 25, 20, 30)),
    ],
  );
}

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

/// The side room of a page of [width] whose content is at most [maxWidth] wide.
double _side(double width, double maxWidth) =>
    AppLayout.sideInset(width, maxWidth: maxWidth);

/// The arrow that closes the page and the profile button, in the top bar.
Finder get _close => find.byTooltip('Close');
Finder get _profile => find.byTooltip('Profile');

void main() {
  setUpAll(loadAppFonts);

  testWidgets('a phone of 320 keeps the Figma column: 20 on the sides', (
    tester,
  ) async {
    await _open(tester, const Size(320, 568));

    expect(
      _rect(tester, find.byType(CreateRoomStepBar)),
      const Rect.fromLTWH(20, 64, 280, 34),
    );
    expect(_rect(tester, _close).left, 20);
    expect(tester.takeException(), isNull);
  });

  group('a tablet held upright (768 x 1024): one column in the middle', () {
    final side = _side(768, AppLayout.formMaxWidth);

    testWidgets('every block is AppLayout.formMaxWidth wide, in the middle', (
      tester,
    ) async {
      await _open(tester, const Size(768, 1024));

      expect(side, (768 - AppLayout.formMaxWidth) / 2);
      expect(
        _rect(tester, find.byType(CreateRoomStepBar)),
        Rect.fromLTWH(side, 64, AppLayout.formMaxWidth, 34),
      );
      for (final type in [
        RoomIdentitySection,
        TimeAndPlaceSection,
        VotingRulesSection,
        CreateRoomFooter,
      ]) {
        final rect = _rect(tester, find.byType(type));
        expect(rect.left, side, reason: '$type');
        expect(rect.width, AppLayout.formMaxWidth, reason: '$type');
      }
      // One under the other, as on a phone.
      expect(
        _rect(tester, find.byType(VotingRulesSection)).top,
        greaterThan(_rect(tester, find.byType(TimeAndPlaceSection)).bottom),
      );
      // The two tiles of the time share the column.
      final tiles = find.byType(RoomTimeTile);
      expect(
        _rect(tester, tiles.at(0)).width,
        (AppLayout.formMaxWidth - 12) / 2,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the top bar keeps its blur from edge to edge, and its buttons '
        'stand over the edges of the column', (tester) async {
      await _open(tester, const Size(768, 1024));

      expect(
        _rect(tester, find.byType(FrostedTopBar)),
        const Rect.fromLTWH(0, 0, 768, 64),
      );
      expect(_rect(tester, _close).left, side);
      expect(_rect(tester, _profile).right, 768 - side);
    });
  });

  group('two columns from 840 on', () {
    testWidgets('1024 x 768: the step line over the two columns; the room and '
        'its time on the left, the rules and the button on the right', (
      tester,
    ) async {
      await _open(tester, const Size(1024, 768));

      final side = _side(1024, CreateRoomLayout.twoColumnMaxWidth);
      final content = 1024 - 2 * side;
      final column = (content - CreateRoomLayout.columnGap) / 2;
      expect(side, AppLayout.pagePadding(WindowSize.expanded));
      expect(
        _rect(tester, find.byType(CreateRoomStepBar)),
        Rect.fromLTWH(side, 64, content, 34),
      );
      final identity = _rect(tester, find.byType(RoomIdentitySection));
      final time = _rect(tester, find.byType(TimeAndPlaceSection));
      final rules = _rect(tester, find.byType(VotingRulesSection));
      final footer = _rect(tester, find.byType(CreateRoomFooter));
      expect(identity, Rect.fromLTWH(side, 122, column, identity.height));
      expect(time.left, side);
      expect(time.top, identity.bottom + 24);
      expect(time.width, column);
      expect(
        rules,
        Rect.fromLTWH(
          side + column + CreateRoomLayout.columnGap,
          122,
          column,
          rules.height,
        ),
      );
      expect(footer.left, rules.left);
      expect(footer.top, rules.bottom + 32);
      expect(footer.width, column);
      // Review Room is on the screen without scrolling.
      expect(footer.bottom, lessThan(768));
      expect(_rect(tester, _close).left, side);
      expect(_rect(tester, _profile).right, 1024 - side);
      expect(tester.takeException(), isNull);
    });

    testWidgets('1440 x 900: the two columns are AppLayout.formMaxWidth wide, '
        'in the middle', (tester) async {
      await _open(tester, const Size(1440, 900));

      final side = _side(1440, CreateRoomLayout.twoColumnMaxWidth);
      expect(side, (1440 - CreateRoomLayout.twoColumnMaxWidth) / 2);
      final identity = _rect(tester, find.byType(RoomIdentitySection));
      final rules = _rect(tester, find.byType(VotingRulesSection));
      expect(identity.left, side);
      expect(identity.width, AppLayout.formMaxWidth);
      expect(rules.top, identity.top);
      expect(rules.right, 1440 - side);
      expect(rules.width, AppLayout.formMaxWidth);
    });

    testWidgets('1920 x 1080: the content stays in the middle', (tester) async {
      await _open(tester, const Size(1920, 1080));

      final side = _side(1920, CreateRoomLayout.twoColumnMaxWidth);
      expect(
        _rect(tester, find.byType(CreateRoomStepBar)),
        Rect.fromLTWH(side, 64, CreateRoomLayout.twoColumnMaxWidth, 34),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('a phone held sideways (844 x 390)', () {
    testWidgets('two columns that scroll together; the end is 24 above the '
        'bottom', (tester) async {
      await _open(tester, const Size(844, 390));

      final identity = _rect(tester, find.byType(RoomIdentitySection));
      final rules = _rect(tester, find.byType(VotingRulesSection));
      expect(rules.top, identity.top);
      expect(rules.left, greaterThan(identity.right));

      await tester.drag(find.text('Room Identity'), const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(_rect(tester, find.byType(CreateRoomFooter)).bottom, 390 - 24);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Review Room with no title scrolls back to the title, under '
        'the top bar', (tester) async {
      await _open(tester, const Size(844, 390));
      await tester.drag(find.text('Room Identity'), const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(_rect(tester, find.text('Session Title')).top, lessThan(0));

      await tester.tap(find.text('Review Room'));
      await tester.pumpAndSettle();

      final title = _rect(tester, find.text('Session Title'));
      expect(title.top, greaterThan(64));
      expect(title.bottom, lessThan(390));
      expect(find.text('Give your room a name.'), findsOneWidget);
    });

    testWidgets('a phone turned sideways while typing keeps the title field '
        'and its keyboard', (tester) async {
      await _open(tester, const Size(390, 844));
      await tester.tap(find.byType(EditableText).first);
      await tester.enterText(find.byType(EditableText).first, 'Night');
      await tester.pump();

      tester.view.physicalSize = const Size(844, 390);
      await tester.pumpAndSettle();

      final field = tester.widget<EditableText>(
        find.byType(EditableText).first,
      );
      expect(field.focusNode.hasFocus, isTrue);
      expect(field.controller.text, 'Night');
      expect(
        _rect(tester, find.byType(VotingRulesSection)).top,
        _rect(tester, find.byType(RoomIdentitySection)).top,
        reason: 'two columns now',
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('a narrow phone (320): the blocks keep their words whole', () {
    /// Draws [child] [width] wide at the top left (a phone of 320 has 280).
    Future<void> pumpIn(WidgetTester tester, double width, Widget child) {
      return tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: width, child: child),
            ),
          ),
        ),
      );
    }

    final section = TimeAndPlaceSection(
      start: DateTime(2026, 10, 25, 22),
      end: DateTime(2026, 10, 26, 3),
      now: DateTime(2026, 10, 25, 20, 30),
      placeTitle: 'No place yet',
      placeSubtitle: 'Add your position to keep the votes inside the venue.',
      hasPlace: false,
      placeActionLabel: 'Use my position',
      onPlaceAction: () {},
    );

    testWidgets('the two time tiles go one under the other, so the hours are '
        'not cut; from 300 on they stand side by side (Figma)', (tester) async {
      await pumpIn(tester, 280, section);

      final tiles = find.byType(RoomTimeTile);
      final first = _rect(tester, tiles.at(0));
      final second = _rect(tester, tiles.at(1));
      expect(first.width, 280);
      expect(second.left, 0);
      expect(second.top, first.bottom + 12);
      final hour = tester.renderObject<RenderParagraph>(find.text('10:00 PM'));
      expect(hour.didExceedMaxLines, isFalse);

      await pumpIn(
        tester,
        TimeAndPlaceSection.tilesSideBySideMinWidth,
        section,
      );
      expect(_rect(tester, tiles.at(1)).top, _rect(tester, tiles.at(0)).top);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the button of the place goes under the sentence', (
      tester,
    ) async {
      await pumpIn(tester, 280, section);

      final card = _rect(tester, find.byType(RoomPlaceCard));
      final sentence = _rect(
        tester,
        find.text('Add your position to keep the votes inside the venue.'),
      );
      final button = _rect(tester, find.text('Use my position'));
      expect(button.top, greaterThan(sentence.bottom));
      expect(sentence.right, lessThanOrEqualTo(card.right - 14));
      expect(
        tester
            .renderObject<RenderParagraph>(
              find.text(
                'Add your position to keep the votes inside the venue.',
              ),
            )
            .didExceedMaxLines,
        isFalse,
      );

      // From 300 on it is on the right of the sentence again (Figma).
      await pumpIn(tester, RoomPlaceCard.actionBesideMinWidth, section);
      expect(
        _rect(tester, find.text('Use my position')).left,
        greaterThan(
          _rect(
            tester,
            find.text('Add your position to keep the votes inside the venue.'),
          ).right,
        ),
      );
    });

    testWidgets('the heading of the rules leaves its small word out, so the '
        'name is whole', (tester) async {
      const heading = RoomSectionHeading(
        iconAsset: 'assets/icons/ballot_16.svg',
        iconSize: Size(15, 16.23),
        title: 'Democratic Voting Rules',
        trailing: 'Core Architecture',
      );
      await pumpIn(tester, 280, heading);

      expect(find.text('Core Architecture'), findsNothing);
      expect(
        tester
            .renderObject<RenderParagraph>(find.text('Democratic Voting Rules'))
            .didExceedMaxLines,
        isFalse,
      );

      await pumpIn(tester, RoomSectionHeading.trailingMinWidth, heading);
      expect(find.text('Core Architecture'), findsOneWidget);
    });

    testWidgets('the page of 320 shows the tiles one under the other', (
      tester,
    ) async {
      await _open(tester, const Size(320, 568));

      final tiles = find.byType(RoomTimeTile);
      expect(_rect(tester, tiles.at(0)).width, 280);
      expect(
        _rect(tester, tiles.at(1)).top,
        _rect(tester, tiles.at(0)).bottom + 12,
      );
    });

    // A 360 and a 375 are phones too: they keep the layout of Figma, only the 320
    // changes (a phone must stay as it was).
    for (final size in const [Size(360, 640), Size(375, 667)]) {
      testWidgets('the page of ${size.width.round()} keeps the layout of '
          'Figma: tiles side by side, the button of the place on the right, '
          'the small word of the rules', (tester) async {
        await _open(tester, size);

        final tiles = find.byType(RoomTimeTile);
        final first = _rect(tester, tiles.at(0));
        final second = _rect(tester, tiles.at(1));
        expect(second.top, first.top);
        expect(second.left, first.right + 12);
        final place = _rect(tester, find.byType(RoomPlaceCard));
        final action = _rect(tester, find.text('Use my position'));
        expect(action.center.dy, closeTo(place.center.dy, 1));
        expect(find.text('Core Architecture'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('a low tablet window (700 x 400) keeps one column in the middle; '
      'the end is 24 above the bottom', (tester) async {
    await _open(tester, const Size(700, 400));

    final side = _side(700, AppLayout.formMaxWidth);
    final identity = _rect(tester, find.byType(RoomIdentitySection));
    expect(identity.left, side);
    expect(identity.width, AppLayout.formMaxWidth);
    expect(
      _rect(tester, find.byType(VotingRulesSection)).top,
      greaterThan(identity.bottom),
    );
    await tester.drag(find.text('Room Identity'), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(_rect(tester, find.byType(CreateRoomFooter)).bottom, 400 - 24);
    expect(tester.takeException(), isNull);
  });
}
