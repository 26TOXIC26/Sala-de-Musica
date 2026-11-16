import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/events/create_room_draft_provider.dart';
import 'package:app/features/events/create_room_layout.dart';
import 'package:app/features/events/create_room_page.dart';
import 'package:app/features/events/review_action_bar.dart';
import 'package:app/features/events/review_governance_card.dart';
import 'package:app/features/events/review_hero_card.dart';
import 'package:app/features/events/review_step_header.dart';
import 'package:app/features/events/review_window_card.dart';
import 'package:app/shared/widgets/frosted_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The review page (step 2 of Create Room) on every size of window (bonus VI.1). A
// phone keeps the Figma frame (`create_room_review_page_test.dart` checks it at 390).
// A tablet keeps the same column in the middle with the bar at the bottom (its blur
// from edge to edge, its sentence and buttons over the column). A big tablet or a
// computer shows the header over two columns and puts the sentence and the buttons
// under the hero, in the left column: no bar over the page. A low window (a phone
// held sideways) keeps its bar, with one row, so Launch is always at hand.

const _note = 'Launching puts the room in Events for everyone.';

/// Opens the Events tab in a window of [size], fills the draft, then opens the form
/// and the review page over it (the stack of the real app).
Future<FakeAuthBackend> _open(WidgetTester tester, Size size) async {
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  final router = await pumpApp(
    tester,
    location: AppRoutes.events,
    adapter: backend.adapter,
    window: size,
    settleTime: const Duration(milliseconds: 100),
    overrides: [
      clockProvider.overrideWithValue(() => DateTime(2026, 10, 25, 20, 30)),
    ],
  );
  final draft = ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp)),
  ).read(createRoomDraftProvider.notifier);
  draft.setTitle('Midnight Grooves & Modular');
  draft.setDescription('Downtempo soul, rare grooves, and dusty breaks.');
  router.push(AppRoutes.createRoom);
  await tester.pumpAndSettle();
  router.push(AppRoutes.createRoomReview);
  await tester.pumpAndSettle();
  return backend;
}

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

Finder _button(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(InkWell));

Finder get _edit => _button('Edit');
Finder get _launch => _button('Launch Room & Open Queue');

void main() {
  setUpAll(loadAppFonts);

  testWidgets('a phone of 320 keeps the bar at the bottom, from edge to edge', (
    tester,
  ) async {
    await _open(tester, const Size(320, 568));

    final bar = _rect(tester, find.byType(ReviewActionBar));
    expect(bar.left, 0);
    expect(bar.width, 320);
    expect(bar.bottom, 568);
    expect(_rect(tester, _edit).left, 20);
    expect(_rect(tester, find.byType(ReviewStepHeader)).left, 20);
    expect(tester.takeException(), isNull);
  });

  group('a tablet held upright (768 x 1024): one column in the middle', () {
    final side = AppLayout.sideInset(768, maxWidth: AppLayout.formMaxWidth);

    testWidgets('the blocks are AppLayout.formMaxWidth wide, in the middle', (
      tester,
    ) async {
      await _open(tester, const Size(768, 1024));

      for (final type in [
        ReviewStepHeader,
        ReviewHeroCard,
        ReviewGovernanceCard,
        ReviewWindowCard,
      ]) {
        final rect = _rect(tester, find.byType(type));
        expect(rect.left, side, reason: '$type');
        expect(rect.width, AppLayout.formMaxWidth, reason: '$type');
      }
      expect(_rect(tester, find.byType(ReviewStepHeader)).top, 64);
      expect(_rect(tester, find.byType(FrostedTopBar)).width, 768);
      expect(_rect(tester, find.byTooltip('Close')).left, side);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the bar keeps its blur from edge to edge; its sentence and '
        'buttons stand over the column', (tester) async {
      await _open(tester, const Size(768, 1024));

      final bar = _rect(tester, find.byType(ReviewActionBar));
      expect(bar, const Rect.fromLTWH(0, 1024 - 102, 768, 102));
      expect(_rect(tester, _edit).left, side);
      expect(_rect(tester, _launch).right, 768 - side);
      expect(_rect(tester, find.text(_note)).center.dx, closeTo(384 + 3, 3));
    });

    testWidgets('the page ends 136 under the last block, like a phone', (
      tester,
    ) async {
      await _open(tester, const Size(768, 1024));

      await tester.drag(find.byType(ReviewHeroCard), const Offset(0, -3000));
      await tester.pumpAndSettle();
      final scroll = _rect(tester, find.byType(SingleChildScrollView));
      expect(
        scroll.bottom - _rect(tester, find.byType(ReviewWindowCard)).bottom,
        136,
      );
    });
  });

  group('two columns from 840 on', () {
    testWidgets('1440 x 900: the header over the two columns; the hero and the '
        'buttons on the left; the rules and the window on the right, on the '
        'screen without scrolling', (tester) async {
      await _open(tester, const Size(1440, 900));

      final side = AppLayout.sideInset(
        1440,
        maxWidth: CreateRoomLayout.twoColumnMaxWidth,
      );
      const column = AppLayout.formMaxWidth;
      expect(find.byType(ReviewActionBar), findsNothing);
      expect(find.byType(ReviewActions), findsOneWidget);
      final header = _rect(tester, find.byType(ReviewStepHeader));
      final hero = _rect(tester, find.byType(ReviewHeroCard));
      final governance = _rect(tester, find.byType(ReviewGovernanceCard));
      final window = _rect(tester, find.byType(ReviewWindowCard));
      final actions = _rect(tester, find.byType(ReviewActions));
      expect(
        header,
        Rect.fromLTWH(
          side,
          64,
          CreateRoomLayout.twoColumnMaxWidth,
          header.height,
        ),
      );
      expect(
        hero,
        Rect.fromLTWH(side, header.bottom + 32, column, hero.height),
      );
      // The buttons are under the hero, in the same column.
      expect(actions.left, side);
      expect(actions.top, hero.bottom + 32);
      expect(actions.width, column);
      expect(actions.bottom, lessThan(900));
      final right = side + column + CreateRoomLayout.columnGap;
      expect(governance.left, right);
      expect(governance.top, hero.top);
      expect(governance.width, column);
      expect(window.left, right);
      expect(window.top, governance.bottom + 32);
      expect(window.width, column);
      // The two columns are about as high as each other (no empty block).
      expect(
        (window.bottom - actions.bottom).abs(),
        lessThan(120),
        reason: 'the columns end near each other',
      );
      // The sentence is on the left of the column, over the buttons.
      expect(tester.widget<Text>(find.text(_note)).textAlign, TextAlign.start);
      expect(_rect(tester, _edit).left, side);
      expect(_rect(tester, _launch).right, side + column);
      expect(tester.takeException(), isNull);
    });

    testWidgets('1920 x 1080: the two columns stay in the middle, at most '
        'CreateRoomLayout.twoColumnMaxWidth wide', (tester) async {
      await _open(tester, const Size(1920, 1080));

      final side = (1920 - CreateRoomLayout.twoColumnMaxWidth) / 2;
      final header = _rect(tester, find.byType(ReviewStepHeader));
      expect(header.left, side);
      expect(header.width, CreateRoomLayout.twoColumnMaxWidth);
      final hero = _rect(tester, find.byType(ReviewHeroCard));
      final governance = _rect(tester, find.byType(ReviewGovernanceCard));
      expect(hero.left, side);
      expect(hero.width, AppLayout.formMaxWidth);
      expect(governance.right, 1920 - side);
      expect(_rect(tester, _launch).bottom, lessThan(1080));
      expect(_rect(tester, find.byTooltip('Close')).left, side);
      expect(_rect(tester, find.byTooltip('Profile')).right, 1920 - side);
      expect(tester.takeException(), isNull);
    });

    testWidgets('1024 x 768: Launch is on the screen without scrolling, and '
        'Edit goes back to the form', (tester) async {
      await _open(tester, const Size(1024, 768));

      final side = AppLayout.sideInset(
        1024,
        maxWidth: CreateRoomLayout.twoColumnMaxWidth,
      );
      final column = (1024 - 2 * side - CreateRoomLayout.columnGap) / 2;
      expect(_rect(tester, find.byType(ReviewHeroCard)).width, column);
      expect(_rect(tester, _launch).bottom, lessThan(768));

      await tester.tap(_edit);
      await tester.pumpAndSettle();
      expect(find.byType(CreateRoomPage), findsOneWidget);
    });

    testWidgets('the Launch of the column sends the room', (tester) async {
      final backend = await _open(tester, const Size(1440, 900));

      await tester.tap(_launch);
      await tester.pumpAndSettle();

      expect(backend.createdEvents, hasLength(1));
      expect(
        backend.createdEvents.single['title'],
        'Midnight Grooves & Modular',
      );
    });

    testWidgets(
      '844 x 390 (a phone held sideways): two columns, and the bar of '
      'one row at the bottom, so Launch is always there',
      (tester) async {
        await _open(tester, const Size(844, 390));

        expect(find.byType(ReviewActions), findsOneWidget);
        expect(
          _rect(tester, find.byType(ReviewGovernanceCard)).top,
          _rect(tester, find.byType(ReviewHeroCard)).top,
        );
        final bar = _rect(tester, find.byType(ReviewActionBar));
        expect(bar, const Rect.fromLTWH(0, 390 - 76, 844, 76));
        final side = AppLayout.sideInset(
          844,
          maxWidth: CreateRoomLayout.twoColumnMaxWidth,
        );
        expect(_rect(tester, _edit).top, _rect(tester, _launch).top);
        expect(_rect(tester, _launch).right, 844 - side);
        expect(_rect(tester, _launch).bottom, lessThan(390));
        // The end of the page is the bar and 16 of air.
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -3000),
        );
        await tester.pumpAndSettle();
        expect(
          _rect(tester, find.byType(ReviewWindowCard)).bottom,
          390 - 76 - 16,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('a window that is wide and low', () {
    testWidgets('740 x 360: one column; the bar has one row (76 high) with the '
        'sentence, Edit and Launch', (tester) async {
      await _open(tester, const Size(740, 360));

      final side = AppLayout.sideInset(740, maxWidth: AppLayout.formMaxWidth);
      final bar = _rect(tester, find.byType(ReviewActionBar));
      expect(bar, const Rect.fromLTWH(0, 360 - 76, 740, 76));
      final edit = _rect(tester, _edit);
      final launch = _rect(tester, _launch);
      expect(edit.top, launch.top);
      expect(edit.left, greaterThan(_rect(tester, find.text(_note)).right));
      expect(launch.left, greaterThan(edit.right));
      expect(launch.width, ReviewActions.oneRowLaunchWidth);
      expect(launch.right, 740 - side);
      expect(
        _rect(tester, find.byType(ReviewHeroCard)).width,
        AppLayout.formMaxWidth,
      );
      // 360 - 64 (top bar) - 76 (bar) leaves room for the page to be read.
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -3000),
      );
      await tester.pumpAndSettle();
      expect(
        _rect(tester, find.byType(ReviewWindowCard)).bottom,
        360 - 76 - 16,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Launch of the bar of one row sends the room', (tester) async {
      final backend = await _open(tester, const Size(740, 360));

      await tester.tap(_launch);
      await tester.pumpAndSettle();

      expect(backend.createdEvents, hasLength(1));
    });

    testWidgets('a phone upright and low (390 x 420) keeps the bar of the '
        'phone, 102 high', (tester) async {
      await _open(tester, const Size(390, 420));

      expect(
        _rect(tester, find.byType(ReviewActionBar)),
        const Rect.fromLTWH(0, 420 - 102, 390, 102),
      );
    });
  });

  group('the bar and the buttons alone', () {
    Widget page(Widget child) {
      return MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Align(alignment: Alignment.bottomCenter, child: child),
        ),
      );
    }

    testWidgets('with no contentMaxWidth the bar keeps 20 on the sides', (
      tester,
    ) async {
      await tester.pumpWidget(
        page(ReviewActionBar(note: _note, onEdit: () {})),
      );

      expect(_rect(tester, _edit).left, 20);
      expect(_rect(tester, _launch).right, 800 - 20);
    });

    testWidgets('with contentMaxWidth the buttons stand in the column; the bar '
        'is as wide as the space', (tester) async {
      await tester.pumpWidget(
        page(
          ReviewActionBar(
            note: _note,
            onEdit: () {},
            contentMaxWidth: AppLayout.formMaxWidth,
          ),
        ),
      );

      final side = AppLayout.sideInset(800, maxWidth: AppLayout.formMaxWidth);
      expect(_rect(tester, find.byType(ReviewActionBar)).width, 800);
      expect(_rect(tester, _edit).left, side);
      expect(_rect(tester, _launch).right, 800 - side);
      expect(tester.getSize(find.byType(ReviewActionBar)).height, 102);
    });

    testWidgets('with oneRow the sentence and the buttons are in one row, 76 '
        'high', (tester) async {
      await tester.pumpWidget(
        page(
          ReviewActionBar(
            note: _note,
            onEdit: () {},
            contentMaxWidth: AppLayout.formMaxWidth,
            oneRow: true,
          ),
        ),
      );

      expect(
        tester.getSize(find.byType(ReviewActionBar)).height,
        ReviewActionBar.oneRowHeight,
      );
      final note = _rect(tester, find.text(_note));
      final edit = _rect(tester, _edit);
      final launch = _rect(tester, _launch);
      expect(note.right, lessThanOrEqualTo(edit.left));
      expect(edit.top, launch.top);
      expect(launch.width, ReviewActions.oneRowLaunchWidth);
      expect(tester.widget<Text>(find.text(_note)).textAlign, TextAlign.start);
    });

    testWidgets('a notch on a side is added to the side room of the bar', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(left: 47, right: 47);
      addTearDown(tester.view.resetPadding);
      await tester.pumpWidget(
        page(
          ReviewActionBar(
            note: _note,
            onEdit: () {},
            contentMaxWidth: AppLayout.formMaxWidth,
          ),
        ),
      );

      final side = AppLayout.sideInset(
        800 - 2 * 47,
        maxWidth: AppLayout.formMaxWidth,
      );
      expect(_rect(tester, _edit).left, closeTo(47 + side, 0.001));
    });

    testWidgets('ReviewActions puts the sentence on the left when asked', (
      tester,
    ) async {
      var edits = 0;
      var launches = 0;
      await tester.pumpWidget(
        page(
          SizedBox(
            width: 500,
            child: ReviewActions(
              note: _note,
              noteCentered: false,
              onEdit: () => edits++,
              onLaunch: () => launches++,
            ),
          ),
        ),
      );

      expect(tester.widget<Text>(find.text(_note)).textAlign, TextAlign.start);
      final row = _rect(tester, find.byType(ReviewActions));
      expect(_rect(tester, find.text(_note)).left, lessThan(row.left + 40));
      await tester.tap(_edit);
      await tester.tap(_launch);
      expect(edits, 1);
      expect(launches, 1);
    });
  });
}
