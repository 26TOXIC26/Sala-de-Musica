import 'dart:ui' show ImageFilter;

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/player/now_playing_view.dart';
import 'package:app/features/player/playback_controls.dart';
import 'package:app/features/player/playback_timeline.dart';
import 'package:app/features/player/room_context_bar.dart';
import 'package:app/features/player/up_next_card.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/track_artwork.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The Now Playing page (the Figma frame `1:1906`, 390 wide). The numbers are the
// ones of Figma, but the page is 26 higher from the progress line down: Figma
// has the tags *Master Lossless* and *Proximity Rig* (26 high) under the artist, and
// the API has nothing for them. The window is 390 x 980 like the frame.

void _nothing() {}

const _room = NowPlayingRoom(
  name: 'Sunday Rooftop Session',
  status: 'Live Sync',
  listeners: 8,
  faces: ['AP', 'EZ', 'ML'],
  moreFaces: 5,
);
const _next = NowPlayingNext(
  title: 'Borderline',
  artist: 'Kadhja Bonet',
  votes: 24,
  queueSize: 14,
);

Future<void> _open(
  WidgetTester tester, {
  String title = 'Sunset Flight',
  String artist = 'Arlo Parks & Ezra',
  String? artworkUrl,
  bool isPlaying = true,
  bool isPreparing = false,
  VoidCallback onClose = _nothing,
  VoidCallback? onProfile = _nothing,
  VoidCallback onPlayPause = _nothing,
  bool full = true,
  VoidCallback? onVote,
  VoidCallback? onSave,
  VoidCallback? onShare,
  VoidCallback? onViewQueue,
  VoidCallback? onSuggest,
  ValueChanged<Duration>? onSeek,
  Size window = const Size(390, 980),
  EdgeInsets inset = EdgeInsets.zero,
}) async {
  tester.view.physicalSize = window;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(padding: inset),
        child: child!,
      ),
      home: Scaffold(
        body: NowPlayingView(
          title: title,
          artist: artist,
          artworkUrl: artworkUrl,
          position: const Duration(minutes: 1, seconds: 42),
          duration: const Duration(minutes: 3, seconds: 35),
          isPlaying: isPlaying,
          isPreparing: isPreparing,
          onClose: onClose,
          onProfile: onProfile,
          onPlayPause: onPlayPause,
          onSeek: onSeek,
          room: full ? _room : null,
          onVote: full ? (onVote ?? _nothing) : onVote,
          onShuffle: full ? _nothing : null,
          onPrevious: full ? _nothing : null,
          onNext: full ? _nothing : null,
          onRepeat: full ? _nothing : null,
          onSave: full ? (onSave ?? _nothing) : onSave,
          onShare: full ? (onShare ?? _nothing) : onShare,
          upNext: full ? _next : null,
          onViewQueue: full ? (onViewQueue ?? _nothing) : onViewQueue,
          onSuggest: full ? (onSuggest ?? _nothing) : onSuggest,
        ),
      ),
    ),
  );
}

Finder _button(String label) => find.descendant(
  of: find.bySemanticsLabel(label),
  matching: find.byType(InkWell),
);

Finder _icon(String file) => find.byWidgetPredicate(
  (widget) =>
      widget is SvgPicture && widget.bytesLoader.toString().contains(file),
);

void main() {
  setUpAll(loadAppFonts);

  group('the whole page, with everything given (Figma 1:1906)', () {
    testWidgets('the parts are where Figma has them (26 higher from the '
        'progress line down: no tags)', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester);

      // Figma y of the part + 64 (the header).
      expect(
        tester.getRect(find.byType(RoomContextBar)),
        const Rect.fromLTWH(20, 64, 350, 42),
      );
      expect(tester.getTopLeft(find.text('Sunset Flight')).dy, 460);
      expect(tester.getTopLeft(find.text('Arlo Parks & Ezra')).dy, 490);
      expect(
        tester.getRect(find.byType(PlaybackTimeline)),
        const Rect.fromLTWH(20, 530, 350, 42),
      );
      expect(
        tester.getRect(find.byType(PlaybackControls)),
        const Rect.fromLTWH(20, 588, 350, 68),
      );
      expect(
        tester.getTopLeft(find.text('Save to Crate')).dy,
        greaterThan(676),
      );
      expect(tester.getRect(_button('Save to Crate')).top, 676);
      expect(tester.getRect(_button('Share Session')).top, 676);
      expect(
        tester.getRect(find.byType(UpNextCard)),
        const Rect.fromLTWH(20, 736, 350, 88),
      );
      expect(
        tester.getRect(_button('Suggest a Track for Room')),
        const Rect.fromLTWH(20, 840, 350, 48),
      );
      handle.dispose();
    });

    testWidgets('the cover: a frame of 310 (chip color, corners of 16, a deep '
        'shadow), 4 inside for the picture of 302 (corners of 12)', (
      tester,
    ) async {
      await _open(tester, artworkUrl: 'https://example.com/cover.jpg');

      // The first one is the big cover (the next song has a small one).
      final picture = find.byType(TrackArtwork).first;
      expect(tester.getRect(picture), const Rect.fromLTWH(44, 130, 302, 302));
      final art = tester.widget<TrackArtwork>(picture);
      expect(art.url, 'https://example.com/cover.jpg');
      expect(art.radius, 12);
      final frame = tester.widget<DecoratedBox>(
        find.ancestor(of: picture, matching: find.byType(DecoratedBox)).first,
      );
      final decoration = frame.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceChip);
      expect(decoration.borderRadius, BorderRadius.circular(16));
      expect(listEquals(decoration.boxShadow, AppShadows.coverCard), isTrue);
      expect(tester.getSize(find.byWidget(frame)), const Size(310, 310));
      // 16 between the room bar and the frame, plus 4.
      expect(tester.getTopLeft(find.byWidget(frame)).dy, 106 + 16 + 4);
    });

    testWidgets('the title is Plus Jakarta Sans SemiBold 22 (a line of 30, '
        'spacing -0.55); the artist is Inter Regular 16, soft, a line of 24', (
      tester,
    ) async {
      await _open(tester);

      final title = tester.widget<Text>(find.text('Sunset Flight')).style!;
      expect(title.fontFamily, AppText.titleFont);
      expect(title.fontSize, 22);
      expect(title.fontWeight, FontWeight.w600);
      expect(title.height! * title.fontSize!, closeTo(30, 0.001));
      expect(title.letterSpacing, -0.55);
      expect(title.color, AppColors.textPrimary);
      expect(tester.getSize(find.text('Sunset Flight')).height, 30);

      final artist = tester.widget<Text>(find.text('Arlo Parks & Ezra')).style!;
      expect(artist.fontFamily, AppText.bodyFont);
      expect(artist.fontSize, 16);
      expect(artist.color, AppColors.textSoft);
      expect(tester.getSize(find.text('Arlo Parks & Ezra')).height, 24);
    });

    testWidgets(
      'the heart: 40 round, the chip color, a cyan heart, 4 under the '
      'top of the title, at the right edge',
      (tester) async {
        final handle = tester.ensureSemantics();
        await _open(tester);

        final heart = tester.getRect(_button('Vote for this song'));
        expect(heart, const Rect.fromLTWH(330, 464, 40, 40));
        final icon = _icon('heart_17.svg');
        expect(tester.getSize(icon).width, closeTo(16.6667, 0.001));
        expect(
          tester.widget<SvgPicture>(icon).colorFilter,
          const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
        );
        final material = tester.widget<Material>(
          find
              .ancestor(
                of: _button('Vote for this song'),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(material.color, AppColors.surfaceChip);
        expect(material.shape, const CircleBorder());
        handle.dispose();
      },
    );

    testWidgets('Save to Crate and Share Session: 44 high, the text field '
        'color, corners of 12, 16 apart, as wide as their content', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester);

      final save = tester.getRect(_button('Save to Crate'));
      final share = tester.getRect(_button('Share Session'));
      expect(save.left, 20);
      expect(save.height, 44);
      expect(share.height, 44);
      expect(share.left - save.right, 16);
      // Figma: 164 and 161 wide; the width is the content (24 + icon + 8 + word + 24).
      expect(save.width, closeTo(164, 6));
      expect(share.width, closeTo(161, 6));
      for (final label in ['Save to Crate', 'Share Session']) {
        final material = tester.widget<Material>(
          find
              .ancestor(of: _button(label), matching: find.byType(Material))
              .first,
        );
        expect(material.color, AppColors.surfaceTextField, reason: label);
        expect(material.borderRadius, BorderRadius.circular(12), reason: label);
        final style = tester.widget<Text>(find.text(label)).style!;
        expect(style.fontWeight, FontWeight.w600, reason: label);
        expect(style.fontSize, 14, reason: label);
        expect(style.letterSpacing, 0.14, reason: label);
        expect(style.color, AppColors.textPrimary, reason: label);
        expect(tester.getSize(find.text(label)).height, 20, reason: label);
      }
      // The icons: the light cyan for Save, the cyan for Share.
      expect(
        tester.widget<SvgPicture>(_icon('list_plus_14.svg')).colorFilter,
        const ColorFilter.mode(AppColors.statusWarning, BlendMode.srcIn),
      );
      expect(
        tester.widget<SvgPicture>(_icon('share_12.svg')).colorFilter,
        const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
      );
      expect(
        tester.getSize(_icon('list_plus_14.svg')),
        const Size(14.25, 10.5),
      );
      expect(tester.getSize(_icon('share_12.svg')), const Size(12, 15.75));
      // 8 between the icon and the word.
      expect(
        tester.getTopLeft(find.text('Save to Crate')).dx -
            tester.getRect(_icon('list_plus_14.svg')).right,
        8,
      );
      handle.dispose();
    });

    testWidgets('Suggest a Track for Room: 350 x 48, the chip color, a cyan '
        'word and icon in the middle', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester);

      final rect = tester.getRect(_button('Suggest a Track for Room'));
      expect(rect.size, const Size(350, 48));
      final material = tester.widget<Material>(
        find
            .ancestor(
              of: _button('Suggest a Track for Room'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.color, AppColors.surfaceChip);
      final style = tester
          .widget<Text>(find.text('Suggest a Track for Room'))
          .style!;
      expect(style.color, AppColors.actionPrimary);
      expect(style.fontWeight, FontWeight.w600);
      expect(
        tester.widget<SvgPicture>(_icon('list_music_14.svg')).colorFilter,
        const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
      );
      // Icon + 8 + word, in the middle of the button.
      final left = tester.getRect(_icon('list_music_14.svg')).left;
      final right = tester.getRect(find.text('Suggest a Track for Room')).right;
      expect((left + right) / 2, closeTo(rect.center.dx, 0.5));
      handle.dispose();
    });

    testWidgets('what Figma draws and the API does not have is never drawn', (
      tester,
    ) async {
      await _open(tester);

      for (final word in [
        '2/5',
        'Lossless',
        'Proximity',
        'Vinyl Groove',
        'SYNCHRONIZED',
        'Synchronized',
        'Sonos',
        'AirPlay',
      ]) {
        expect(find.textContaining(word), findsNothing, reason: word);
      }
    });
  });

  group('the header', () {
    testWidgets('64 high: a down arrow of 44 on the left, MUSIC ROOM over Now '
        'Playing, the profile button on the right', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester);

      expect(tester.getSize(find.byType(AppTopBar)).height, 64);
      expect(
        tester.getRect(find.byTooltip('Close')),
        const Rect.fromLTWH(20, 10, 44, 44),
      );
      expect(_icon('chevron_down.svg'), findsOneWidget);
      expect(find.text('MUSIC ROOM'), findsOneWidget);
      final title = tester.widget<Text>(find.text('Now Playing')).style!;
      expect(title.fontFamily, AppText.titleFont);
      expect(title.fontSize, 18);
      expect(title.height! * title.fontSize!, closeTo(24, 0.001));
      expect(title.letterSpacing, -0.09);
      expect(tester.getSize(find.text('Now Playing')).height, 24);
      expect(find.byType(TopBarProfileButton), findsOneWidget);
      expect(tester.getRect(find.byType(TopBarProfileButton)).right, 370);
      handle.dispose();
    });

    testWidgets('it sits over a blur in the page color at 85%, with a shadow '
        'under it', (tester) async {
      await _open(tester);

      final blur = find.descendant(
        of: find.byType(NowPlayingView),
        matching: find.byType(BackdropFilter),
      );
      expect(blur, findsOneWidget);
      // Figma: a blur of 24, which is a sigma of 12 in Flutter.
      expect(
        tester.widget<BackdropFilter>(blur).filter,
        ImageFilter.blur(sigmaX: 12, sigmaY: 12),
      );
      final color = tester.widget<ColoredBox>(
        find.descendant(of: blur, matching: find.byType(ColoredBox)).first,
      );
      expect(color.color.a, closeTo(0.85, 0.005));
      expect(
        color.color.toARGB32() & 0xFFFFFF,
        AppColors.backgroundPage.toARGB32() & 0xFFFFFF,
      );
      final shadow = tester.widget<DecoratedBox>(
        find.ancestor(of: blur, matching: find.byType(DecoratedBox)).first,
      );
      expect(
        listEquals(
          (shadow.decoration as BoxDecoration).boxShadow,
          AppShadows.playerHeader,
        ),
        isTrue,
      );
    });

    testWidgets('the arrow closes the page; the profile button is its own '
        'callback', (tester) async {
      final handle = tester.ensureSemantics();
      final taps = <String>[];
      await _open(
        tester,
        onClose: () => taps.add('close'),
        onProfile: () => taps.add('profile'),
      );

      await tester.tap(find.byTooltip('Close'));
      await tester.tap(find.byType(TopBarProfileButton));

      expect(taps, ['close', 'profile']);
      handle.dispose();
    });

    testWidgets('no onProfile: the place on the right is empty', (
      tester,
    ) async {
      await _open(tester, onProfile: null);

      expect(find.byType(TopBarProfileButton), findsNothing);
    });

    testWidgets(
      'a phone with a notch: the header is higher by the notch and the '
      'page starts under it',
      (tester) async {
        await _open(tester, inset: const EdgeInsets.only(top: 44, bottom: 20));

        expect(tester.getRect(find.byType(AppTopBar)).top, 44);
        expect(tester.getRect(find.byType(RoomContextBar)).top, 44 + 64);
      },
    );
  });

  group('a part that is not given is not drawn, and the rest moves up', () {
    testWidgets('the player alone: the cover, the title, the line and the big '
        'button', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, full: false);

      expect(find.byType(RoomContextBar), findsNothing);
      expect(find.byType(UpNextCard), findsNothing);
      expect(find.bySemanticsLabel('Vote for this song'), findsNothing);
      expect(find.bySemanticsLabel('Save to Crate'), findsNothing);
      expect(find.bySemanticsLabel('Share Session'), findsNothing);
      expect(find.bySemanticsLabel('Suggest a Track for Room'), findsNothing);
      expect(find.bySemanticsLabel('Shuffle'), findsNothing);
      expect(find.byType(PlaybackTimeline), findsOneWidget);
      expect(find.bySemanticsLabel('Pause preview'), findsOneWidget);
      // The cover is 16 + 4 under the header (no room bar to push it down).
      expect(tester.getTopLeft(find.byType(TrackArtwork)).dy, 64 + 16 + 4 + 4);
      handle.dispose();
    });

    testWidgets('only Share: it is alone, at the left', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, full: false, onShare: () {});

      expect(find.bySemanticsLabel('Save to Crate'), findsNothing);
      expect(tester.getRect(_button('Share Session')).left, 20);
      handle.dispose();
    });

    testWidgets('only Save: it is alone, at the left', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, full: false, onSave: () {});

      expect(find.bySemanticsLabel('Share Session'), findsNothing);
      expect(tester.getRect(_button('Save to Crate')).left, 20);
      handle.dispose();
    });

    testWidgets('only the heart', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, full: false, onVote: () {});

      expect(find.bySemanticsLabel('Vote for this song'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('only Suggest', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, full: false, onSuggest: () {});

      expect(find.bySemanticsLabel('Suggest a Track for Room'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('the next song without a link: no View Queue', (tester) async {
      await _open(tester);
      expect(find.text('View Queue (14)'), findsOneWidget);
    });
  });

  group('the song and the player', () {
    testWidgets('a long title goes on 2 lines and ends with "..."; the heart '
        'stays at the right', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(
        tester,
        title:
            'Harder, Better, Faster, Stronger (Alive 2007 Remastered Edition)',
        artist: 'Daft Punk, Pharrell Williams and a very long list of names',
      );

      expect(tester.getSize(find.textContaining('Harder')).height, 60);
      // The artist stays on one line.
      expect(tester.getSize(find.textContaining('Daft Punk')).height, 24);
      final heart = tester.getRect(_button('Vote for this song'));
      expect(heart.right, 370);
      // The title takes the room that the heart leaves, with 8 between them.
      expect(
        heart.left - tester.getRect(find.textContaining('Harder')).right,
        8,
      );
      expect(tester.takeException(), isNull);
      handle.dispose();
    });

    testWidgets('the playing flag and the fetching flag reach the big button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester, isPlaying: false);
      expect(find.bySemanticsLabel('Play preview'), findsOneWidget);
      expect(_icon('play_20.svg'), findsOneWidget);

      await _open(tester, isPreparing: true);
      expect(find.bySemanticsLabel('Loading preview'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('the time and the length reach the line', (tester) async {
      await _open(tester);

      expect(find.text('1:42'), findsOneWidget);
      expect(find.text('3:35'), findsOneWidget);
    });

    testWidgets(
      'onSeek reaches the line: a tap on the middle gives the middle',
      (tester) async {
        final places = <Duration>[];
        await _open(tester, onSeek: places.add);

        final line = tester.getRect(find.byType(PlaybackTimeline));
        await tester.tapAt(Offset(line.center.dx, line.top + 12));

        // The middle of 3:35 (215 seconds) is 107.5.
        expect(places, [const Duration(milliseconds: 107500)]);
      },
    );

    testWidgets('without onSeek the line only shows', (tester) async {
      await _open(tester);

      final line = tester.getRect(find.byType(PlaybackTimeline));
      // Nothing throws, nothing reacts.
      await tester.tapAt(Offset(line.center.dx, line.top + 12));
      expect(tester.takeException(), isNull);
      expect(
        tester.widget<PlaybackTimeline>(find.byType(PlaybackTimeline)).onSeek,
        isNull,
      );
    });

    testWidgets('every button calls its own callback', (tester) async {
      final handle = tester.ensureSemantics();
      final taps = <String>[];
      await _open(
        tester,
        onPlayPause: () => taps.add('play'),
        onVote: () => taps.add('vote'),
        onSave: () => taps.add('save'),
        onShare: () => taps.add('share'),
        onViewQueue: () => taps.add('queue'),
        onSuggest: () => taps.add('suggest'),
      );

      for (final label in [
        'Pause preview',
        'Vote for this song',
        'Save to Crate',
        'Share Session',
        'View Queue (14)',
        'Suggest a Track for Room',
      ]) {
        await tester.ensureVisible(find.bySemanticsLabel(label));
        await tester.tap(find.bySemanticsLabel(label));
      }

      expect(taps, ['play', 'vote', 'save', 'share', 'queue', 'suggest']);
      handle.dispose();
    });
  });

  group('a short window', () {
    testWidgets('the page scrolls under the header, which stays at the top', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester, window: const Size(390, 600));

      final headerBefore = tester.getRect(find.byType(AppTopBar));
      final suggestBefore = tester.getTopLeft(
        find.text('Suggest a Track for Room'),
      );
      expect(suggestBefore.dy, greaterThan(600));

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -400),
      );
      await tester.pump();

      expect(tester.getRect(find.byType(AppTopBar)), headerBefore);
      expect(
        tester.getTopLeft(find.text('Suggest a Track for Room')).dy,
        lessThan(suggestBefore.dy - 300),
      );
      // The room bar went up under the header.
      expect(tester.getRect(find.byType(RoomContextBar)).top, lessThan(64));
      handle.dispose();
    });

    testWidgets('a phone with a home line: the end of the page has 24 and the '
        'line under the last button', (tester) async {
      await _open(
        tester,
        window: const Size(390, 600),
        inset: const EdgeInsets.only(bottom: 20),
      );

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();

      final last = tester.getRect(find.text('Suggest a Track for Room'));
      // The word is in the middle of the button of 48 (14 under the word is its end).
      expect(600 - last.bottom, 24 + 20 + (48 - 20) / 2);
    });

    testWidgets('the end of the page has 24 under the last button', (
      tester,
    ) async {
      await _open(tester, window: const Size(390, 600));

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();

      final last = tester.getRect(
        find.bySemanticsLabel('Suggest a Track for Room'),
      );
      expect(600 - last.bottom, 24);
    });
  });
}
