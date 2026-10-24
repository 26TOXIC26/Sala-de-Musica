import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/data/player_controller.dart';
import 'package:app/data/track.dart';
import 'package:app/features/dev/track_search_demo.dart' show sampleTracks;
import 'package:app/features/search/adding_to_pill.dart';
import 'package:app/features/search/track_row.dart';
import 'package:app/features/search/track_search_view.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/empty_state.dart';
import 'package:app/shared/widgets/small_pill_button.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The inside of the track search, state by state. The numbers come from the Figma
// frames `17:49571` (start), `17:49452` (results), `17:49618` (no results) and
// `17:49663` (already queued). The view starts at (20, 0) here: Figma has it 12
// under the top bar of the sheet, so every Figma y is 12 less here.

Future<TextEditingController> _open(
  WidgetTester tester, {
  TrackSearchPhase phase = TrackSearchPhase.start,
  String text = '',
  String query = '',
  List<String> recent = const ['Daft Punk', 'Tame Impala', 'M83'],
  List<Track> tracks = sampleTracks,
  Set<String> addedIds = const {'one-more-time'},
  bool showQueuedBanner = false,
  Set<String> addingIds = const {},
  String? playingId,
  PlayStatus playStatus = PlayStatus.idle,
  String? errorMessage,
  String? problemMessage,
  VoidCallback? onRetry,
  ValueChanged<String>? onChanged,
  ValueChanged<String>? onSubmitted,
  ValueChanged<String>? onRecentTap,
  ValueChanged<Track>? onPlay,
  ValueChanged<Track>? onAdd,
  VoidCallback? onGoToQueue,
}) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final controller = TextEditingController(text: text);
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TrackSearchView(
            targetName: 'Sunday Rooftop Session',
            controller: controller,
            phase: phase,
            query: query,
            recent: recent,
            tracks: tracks,
            addedIds: addedIds,
            showQueuedBanner: showQueuedBanner,
            addingIds: addingIds,
            playingId: playingId,
            playStatus: playStatus,
            errorMessage: errorMessage,
            problemMessage: problemMessage,
            onRetry: onRetry,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            onRecentTap: onRecentTap,
            onPlay: onPlay,
            onAdd: onAdd,
            onGoToQueue: onGoToQueue,
          ),
        ),
      ),
    ),
  );
  return controller;
}

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

void main() {
  setUpAll(loadAppFonts);

  group('the start (Figma 17:49571)', () {
    testWidgets('the pill, the box, RECENT, the chips and the hint are 24 '
        'apart', (tester) async {
      await _open(tester);

      expect(
        _rect(tester, find.byType(AddingToPill)),
        const Rect.fromLTWH(20, 0, 350, 34),
      );
      expect(
        _rect(tester, find.byType(AppTextField)),
        const Rect.fromLTWH(20, 58, 350, 48),
      );
      final label = _rect(tester, find.text('RECENT'));
      expect(label.top, 130);
      expect(label.height, 18);
      final chip = _rect(
        tester,
        find.ancestor(
          of: find.text('Daft Punk'),
          matching: find.byType(StatusPill),
        ),
      );
      expect(chip.top, 172);
      expect(chip.height, 26);
      expect(
        _rect(tester, find.text('Try an artist or a song name.')).top,
        222,
      );
      expect(tester.getSize(find.byType(TrackSearchView)).height, 240);
    });

    testWidgets('the text of Adding to uses the name of the target', (
      tester,
    ) async {
      await _open(tester);

      expect(find.text('Adding to: Sunday Rooftop Session'), findsOneWidget);
    });

    testWidgets('the box: the magnifier, the hint, no x, no focus line', (
      tester,
    ) async {
      await _open(tester);

      final field = tester.widget<AppTextField>(find.byType(AppTextField));
      expect(field.hintText, 'Search artists or tracks');
      expect(field.leadingIconAsset, 'assets/icons/search.svg');
      expect(field.clearable, isTrue);
      expect(find.bySemanticsLabel('Clear'), findsNothing);
    });

    testWidgets('RECENT is Body/12 Medium in cyan; the hint is Body/12 in '
        'soft', (tester) async {
      await _open(tester);

      final label = tester.widget<Text>(find.text('RECENT')).style!;
      expect(label.color, AppColors.accentCyan);
      expect(label.fontWeight, FontWeight.w500);
      expect(label.fontSize, 12);
      final hint = tester
          .widget<Text>(find.text('Try an artist or a song name.'))
          .style!;
      expect(
        tester
            .widget<Text>(find.text('Try an artist or a song name.'))
            .textAlign,
        TextAlign.center,
      );
      expect(hint.color, AppColors.textSoft);
      expect(hint.fontSize, 12);
    });

    testWidgets('the chips are 8 apart, the chip color, with soft text', (
      tester,
    ) async {
      await _open(tester);

      Rect chip(String text) => _rect(
        tester,
        find.ancestor(of: find.text(text), matching: find.byType(StatusPill)),
      );
      expect(chip('Daft Punk').left, 20);
      expect(
        chip('Tame Impala').left,
        closeTo(chip('Daft Punk').right + 8, 0.01),
      );
      expect(chip('M83').left, closeTo(chip('Tame Impala').right + 8, 0.01));
      final pill = tester.widget<StatusPill>(
        find.ancestor(of: find.text('M83'), matching: find.byType(StatusPill)),
      );
      expect(pill.background, AppColors.surfaceChip);
      expect(pill.color, AppColors.textSoft);
    });

    testWidgets('a tap on a chip gives its text to onRecentTap', (
      tester,
    ) async {
      final taps = <String>[];
      await _open(tester, onRecentTap: taps.add);

      await tester.tap(find.text('Tame Impala'));
      await tester.pump();

      expect(taps, ['Tame Impala']);
    });

    testWidgets('no recent searches: no RECENT and no chips, only the hint '
        '24 under the box', (tester) async {
      await _open(tester, recent: const []);

      expect(find.text('RECENT'), findsNothing);
      expect(find.byType(StatusPill), findsNothing);
      expect(
        _rect(tester, find.text('Try an artist or a song name.')).top,
        130,
      );
    });

    testWidgets('a chip without onRecentTap does nothing', (tester) async {
      await _open(tester);

      await tester.tap(find.text('M83'));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    testWidgets('the chips are buttons for a screen reader (only with a '
        'handler)', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, onRecentTap: (_) {});
      expect(
        tester.getSemantics(find.bySemanticsLabel('M83')),
        isSemantics(label: 'M83', isButton: true, hasTapAction: true),
      );
      await _open(tester);
      expect(
        tester.getSemantics(find.bySemanticsLabel('M83')),
        isNot(isSemantics(isButton: true)),
      );
      handle.dispose();
    });
  });

  group('the results (Figma 17:49452)', () {
    Future<void> openResults(
      WidgetTester tester, {
      bool showQueuedBanner = false,
      ValueChanged<Track>? onPlay,
      ValueChanged<Track>? onAdd,
    }) async {
      await _open(
        tester,
        phase: TrackSearchPhase.results,
        text: 'daft punk',
        query: 'daft punk',
        showQueuedBanner: showQueuedBanner,
        onPlay: onPlay ?? (_) {},
        onAdd: onAdd ?? (_) {},
      );
    }

    testWidgets('the parts are 20 apart: the box at 54, the songs at 122', (
      tester,
    ) async {
      await openResults(tester);

      expect(_rect(tester, find.byType(AddingToPill)).top, 0);
      expect(_rect(tester, find.byType(AppTextField)).top, 54);
      expect(_rect(tester, find.byType(TrackRow).first).top, 122);
    });

    testWidgets('7 songs, 12 apart, with the heights of Figma', (tester) async {
      await openResults(tester);

      final rows = find.byType(TrackRow);
      expect(rows, findsNWidgets(7));
      final tops = [for (var i = 0; i < 7; i++) _rect(tester, rows.at(i)).top];
      final heights = [
        for (var i = 0; i < 7; i++) _rect(tester, rows.at(i)).height,
      ];
      expect(heights, [108, 90, 108, 112, 100, 100, 108]);
      expect(tops, [122, 242, 344, 464, 588, 700, 812]);
    });

    testWidgets('the songs are in the order that they are given, with their '
        'titles and lengths', (tester) async {
      await openResults(tester);

      for (final text in [
        'Get Lucky',
        '6:09',
        'One More Time',
        '5:20',
        'Instant Crush',
        '5:37',
        'Harder, Better, Faster, Stronger',
        '3:45',
        'Digital Love',
        '5:01',
        'Around the World',
        '7:09',
        'Lose Yourself to Dance',
        '5:53',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('a song in addedIds says Added; the others have Add', (
      tester,
    ) async {
      await openResults(tester);

      expect(find.text('Added'), findsOneWidget);
      expect(find.text('Add'), findsNWidgets(6));
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.text('One More Time'),
            matching: find.byType(TrackRow),
          ),
          matching: find.text('Added'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the box has the text, the x, and the focus line when it has '
        'the focus', (tester) async {
      await openResults(tester);
      await tester.tap(find.byType(TextField));
      await tester.pump();

      expect(find.bySemanticsLabel('Clear'), findsOneWidget);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'daft punk',
      );
    });

    testWidgets('the note "Previews are 30 seconds long." is 20 under the last '
        'song, centered, Body/12 in soft', (tester) async {
      await openResults(tester);

      final note = find.text('Previews are 30 seconds long.');
      final rect = _rect(tester, note);
      expect(rect.top, 940);
      expect(rect.height, 18);
      expect(rect.center.dx, 195);
      expect(tester.widget<Text>(note).textAlign, TextAlign.center);
      final style = tester.widget<Text>(note).style!;
      expect(style.color, AppColors.textSoft);
      expect(style.fontSize, 12);
      expect(tester.getSize(find.byType(TrackSearchView)).height, 958);
    });

    testWidgets('each row is its own stop for a screen reader, with only its '
        'own label (the rows do not merge)', (tester) async {
      final handle = tester.ensureSemantics();
      await openResults(tester);

      expect(
        tester
            .getSemantics(
              find.bySemanticsLabel(
                'Get Lucky, Daft Punk · Random Access Memories, 6:09',
              ),
            )
            .label,
        'Get Lucky, Daft Punk · Random Access Memories, 6:09',
      );
      expect(
        tester
            .getSemantics(
              find.bySemanticsLabel(
                'One More Time, Daft Punk · Discovery, 5:20, Added',
              ),
            )
            .label,
        'One More Time, Daft Punk · Discovery, 5:20, Added',
      );
      handle.dispose();
    });

    testWidgets('play and Add give the song of their row', (tester) async {
      final played = <Track>[];
      final added = <Track>[];
      await openResults(tester, onPlay: played.add, onAdd: added.add);

      await tester.tap(find.bySemanticsLabel('Play preview of Digital Love'));
      await tester.pump();
      await tester.ensureVisible(find.text('Add').first);
      await tester.tap(find.text('Add').first);
      await tester.pump();

      expect(played.map((t) => t.id), ['digital-love']);
      expect(added.map((t) => t.id), ['get-lucky']);
    });

    testWidgets('without onPlay and onAdd the buttons are pale', (
      tester,
    ) async {
      await _open(tester, phase: TrackSearchPhase.results, text: 'daft');

      expect(
        tester.widgetList<Opacity>(
          find.descendant(
            of: find.byType(TrackRow),
            matching: find.byWidgetPredicate(
              (widget) => widget is Opacity && widget.opacity == 0.4,
            ),
          ),
        ),
        hasLength(7 + 6),
      );
    });

    testWidgets('the text field gets onChanged and onSubmitted', (
      tester,
    ) async {
      final changes = <String>[];
      final submits = <String>[];
      await _open(
        tester,
        phase: TrackSearchPhase.results,
        onChanged: changes.add,
        onSubmitted: submits.add,
      );

      await tester.enterText(find.byType(TextField), 'daft');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();

      expect(changes, ['daft']);
      expect(submits, ['daft']);
    });
  });

  group('no results (Figma 17:49618)', () {
    testWidgets('the empty state is 264 high, 20 under the box', (
      tester,
    ) async {
      await _open(
        tester,
        phase: TrackSearchPhase.none,
        text: 'zzzxq',
        query: 'zzzxq',
      );

      expect(
        _rect(tester, find.byType(EmptyState)),
        const Rect.fromLTWH(20, 122, 350, 264),
      );
      final empty = tester.widget<EmptyState>(find.byType(EmptyState));
      expect(empty.iconAsset, 'assets/icons/search_x_40.svg');
      expect(empty.title, 'No songs found for “zzzxq”.');
      expect(empty.message, 'Try another name.');
      expect(empty.actionLabel, isNull);
    });

    testWidgets('the title and the sentence are on the page', (tester) async {
      await _open(
        tester,
        phase: TrackSearchPhase.none,
        text: 'zzzxq',
        query: 'zzzxq',
      );

      expect(find.text('No songs found for “zzzxq”.'), findsOneWidget);
      expect(find.text('Try another name.'), findsOneWidget);
      expect(find.byType(TrackRow), findsNothing);
      expect(find.text('RECENT'), findsNothing);
    });

    testWidgets('the sentence has the text that was searched', (tester) async {
      await _open(tester, phase: TrackSearchPhase.none, query: 'm83 live');

      expect(find.text('No songs found for “m83 live”.'), findsOneWidget);
    });
  });

  group('already queued (Figma 17:49663)', () {
    Future<void> openQueued(WidgetTester tester, {VoidCallback? onGoToQueue}) {
      return _open(
        tester,
        phase: TrackSearchPhase.results,
        text: 'daft punk',
        query: 'daft punk',
        showQueuedBanner: true,
        onGoToQueue: onGoToQueue ?? () {},
      );
    }

    testWidgets('the banner is on top, 84 high, and everything moves down by '
        '104', (tester) async {
      await openQueued(tester);

      expect(
        _rect(tester, find.byType(AppBanner)),
        const Rect.fromLTWH(20, 0, 350, 84),
      );
      expect(_rect(tester, find.byType(AddingToPill)).top, 104);
      expect(_rect(tester, find.byType(AppTextField)).top, 158);
      expect(_rect(tester, find.byType(TrackRow).first).top, 226);
    });

    testWidgets('the banner is a warning with the sentence and the link', (
      tester,
    ) async {
      await openQueued(tester);

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.warning);
      expect(
        banner.message,
        'This track is already in the queue. You can upvote it instead.',
      );
      expect(banner.linkLabel, 'Go to the queue');
    });

    testWidgets('the link calls onGoToQueue', (tester) async {
      var taps = 0;
      await openQueued(tester, onGoToQueue: () => taps++);

      await tester.tap(find.text('Go to the queue'));
      await tester.pump();

      expect(taps, 1);
    });

    testWidgets('without onGoToQueue the banner has no link', (tester) async {
      await _open(
        tester,
        phase: TrackSearchPhase.results,
        showQueuedBanner: true,
      );

      expect(find.text('Go to the queue'), findsNothing);
      expect(find.byType(AppBanner), findsOneWidget);
    });

    testWidgets('no banner when showQueuedBanner is false', (tester) async {
      await _open(tester, phase: TrackSearchPhase.results);

      expect(find.byType(AppBanner), findsNothing);
    });

    testWidgets('the banner also shows at the start, with the gaps of 24', (
      tester,
    ) async {
      await _open(tester, showQueuedBanner: true);

      // (No link here: the banner is 12 + 36 + 12 = 60 high, then 24.)
      expect(_rect(tester, find.byType(AppBanner)).height, 60);
      expect(_rect(tester, find.byType(AddingToPill)).top, 84);
    });
  });

  group('the wait and the problem (3.2: Figma has no look, plan.md 4.6)', () {
    testWidgets('the wait: a cyan spinner of 36, 36 under the box, in the '
        'middle, and nothing else under the box', (tester) async {
      await _open(tester, phase: TrackSearchPhase.loading, text: 'daft');

      final spinner = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(spinner.color, AppColors.accentCyan);
      expect(spinner.semanticsLabel, 'Searching');
      final rect = _rect(tester, find.byType(CircularProgressIndicator));
      expect(rect.center.dx, 195);
      // The box ends at 102 (54 + 48), then 20, then 36.
      expect(rect.top, 158);
      expect(find.byType(TrackRow), findsNothing);
      expect(find.text('RECENT'), findsNothing);
      expect(find.byType(EmptyState), findsNothing);
    });

    testWidgets('the parts are 20 apart while it waits', (tester) async {
      await _open(tester, phase: TrackSearchPhase.loading);

      expect(_rect(tester, find.byType(AppTextField)).top, 54);
    });

    testWidgets('a problem: the error banner with the sentence, 20 under the '
        'box, and the link Try again', (tester) async {
      await _open(
        tester,
        phase: TrackSearchPhase.error,
        errorMessage: 'Too many tries. Wait a minute.',
        onRetry: () {},
      );

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.error);
      expect(banner.message, 'Too many tries. Wait a minute.');
      expect(banner.linkLabel, 'Try again');
      expect(_rect(tester, find.byType(AppBanner)).top, 122);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(TrackRow), findsNothing);
    });

    testWidgets('a problem with no sentence says Something went wrong.', (
      tester,
    ) async {
      await _open(tester, phase: TrackSearchPhase.error);

      expect(find.text('Something went wrong.'), findsOneWidget);
    });

    testWidgets('Try again calls onRetry', (tester) async {
      var retries = 0;
      await _open(
        tester,
        phase: TrackSearchPhase.error,
        errorMessage: 'x',
        onRetry: () => retries++,
      );

      await tester.tap(find.text('Try again'));
      await tester.pump();

      expect(retries, 1);
    });

    testWidgets('a song that the backend is adding has a pale Add (the others '
        'do not)', (tester) async {
      await _open(
        tester,
        phase: TrackSearchPhase.results,
        text: 'daft',
        addingIds: {'get-lucky'},
        onAdd: (_) {},
      );

      final rows = tester.widgetList<TrackRow>(find.byType(TrackRow)).toList();
      expect(rows.first.isAdding, isTrue);
      expect(rows.skip(1).any((row) => row.isAdding), isFalse);
      final buttons = tester
          .widgetList<SmallPillButton>(find.byType(SmallPillButton))
          .toList();
      expect(buttons.first.onPressed, isNull);
      expect(buttons[1].onPressed, isNotNull);
    });
  });

  group('the previews (3.3)', () {
    testWidgets('only the row of playingId shows the pause icon', (
      tester,
    ) async {
      await _open(
        tester,
        phase: TrackSearchPhase.results,
        text: 'daft',
        playingId: 'one-more-time',
        playStatus: PlayStatus.playing,
        onPlay: (_) {},
      );

      final rows = tester.widgetList<TrackRow>(find.byType(TrackRow)).toList();
      expect(
        [for (final row in rows) row.isPlaying],
        [false, true, false, false, false, false, false],
      );
      expect(rows.any((row) => row.isPreparing), isFalse);
    });

    testWidgets('only the row of playingId shows the spinner while it loads', (
      tester,
    ) async {
      await _open(
        tester,
        phase: TrackSearchPhase.results,
        text: 'daft',
        playingId: 'get-lucky',
        playStatus: PlayStatus.loading,
        onPlay: (_) {},
      );

      final rows = tester.widgetList<TrackRow>(find.byType(TrackRow)).toList();
      expect(
        [for (final row in rows) row.isPreparing],
        [true, false, false, false, false, false, false],
      );
      expect(rows.any((row) => row.isPlaying), isFalse);
    });

    testWidgets('a song that waits (paused) shows the triangle', (
      tester,
    ) async {
      await _open(
        tester,
        phase: TrackSearchPhase.results,
        text: 'daft',
        playingId: 'get-lucky',
        playStatus: PlayStatus.paused,
        onPlay: (_) {},
      );

      final rows = tester.widgetList<TrackRow>(find.byType(TrackRow));
      expect(rows.any((row) => row.isPlaying || row.isPreparing), isFalse);
    });

    testWidgets('no song loaded: nobody plays', (tester) async {
      await _open(
        tester,
        phase: TrackSearchPhase.results,
        text: 'daft',
        onPlay: (_) {},
      );

      final rows = tester.widgetList<TrackRow>(find.byType(TrackRow));
      expect(rows.any((row) => row.isPlaying || row.isPreparing), isFalse);
    });

    testWidgets('a song with no preview has a pale play button, the others '
        'have an action', (tester) async {
      await _open(
        tester,
        phase: TrackSearchPhase.results,
        text: 'daft',
        tracks: [
          sampleTracks.first,
          const Track(id: 'x', title: 'No preview', artist: 'A'),
        ],
        onPlay: (_) {},
      );

      final rows = tester.widgetList<TrackRow>(find.byType(TrackRow)).toList();
      expect(rows[0].onPlay, isNotNull);
      expect(rows[1].onPlay, isNull);
    });
  });

  group('a problem of Add or of a preview (3.3)', () {
    testWidgets('a red banner on top, 84 high at most, and everything moves '
        'down (60 high: one line, then 20)', (tester) async {
      await _open(
        tester,
        phase: TrackSearchPhase.results,
        problemMessage: 'This preview cannot be played right now.',
      );

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.error);
      expect(banner.message, 'This preview cannot be played right now.');
      expect(banner.linkLabel, isNull);
      final box = _rect(tester, find.byType(AppBanner));
      expect(box.top, 0);
      expect(_rect(tester, find.byType(AddingToPill)).top, box.height + 20);
    });

    testWidgets('no problem: no banner', (tester) async {
      await _open(tester, phase: TrackSearchPhase.results);

      expect(find.byType(AppBanner), findsNothing);
    });

    testWidgets('the banner of a song that is in the queue comes first, there '
        'is only one banner', (tester) async {
      await _open(
        tester,
        phase: TrackSearchPhase.results,
        showQueuedBanner: true,
        problemMessage: 'x',
      );

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.warning);
    });

    testWidgets('at the start the banner has the gaps of 24', (tester) async {
      await _open(tester, problemMessage: 'This song has no preview.');

      final box = _rect(tester, find.byType(AppBanner));
      expect(_rect(tester, find.byType(AddingToPill)).top, box.height + 24);
    });
  });
}
