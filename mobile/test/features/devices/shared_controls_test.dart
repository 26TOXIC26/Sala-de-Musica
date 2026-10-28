import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/data/device.dart';
import 'package:app/features/devices/delegate_row.dart';
import 'package:app/features/devices/device_card.dart';
import 'package:app/features/devices/devices_buttons.dart';
import 'package:app/features/devices/devices_intro.dart';
import 'package:app/features/devices/shared_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The controls of a device that a friend gave to the user (mini phase 7.5), at the
// bottom of its card.

SharedControls _controls({
  DeviceScope scope = DeviceScope.full,
  bool playing = false,
  VoidCallback? onPlay,
  VoidCallback? onPause,
  VoidCallback? onChooseSong,
}) => SharedControls(
  scope: scope,
  playing: playing,
  onPlay: onPlay,
  onPause: onPause,
  onChooseSong: onChooseSong,
);

Finder _button(String label) => find.byWidgetPredicate(
  (widget) => widget is DeviceActionButton && widget.label == label,
);

void main() {
  setUpAll(loadAppFonts);

  testWidgets('FULL: the words of the scope, Play and Choose a song', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(_controls(onPlay: () {}, onChooseSong: () {})),
    );

    expect(find.text('Full playback + song choice'), findsOneWidget);
    expect(_button('Play'), findsOneWidget);
    expect(_button('Pause'), findsNothing);
    expect(_button('Choose a song'), findsOneWidget);
    // In a row of 28 (the buttons), 4 under the top; the words on the left, the
    // buttons at the right end, 8 apart.
    final song = tester.getRect(_button('Choose a song'));
    final play = tester.getRect(_button('Play'));
    expect(song.right, closeTo(350, 0.01));
    expect(play.right, closeTo(song.left - 8, 0.01));
    expect(song.top, 4);
    expect(song.height, 28);
    final words = tester.getRect(find.text('Full playback + song choice'));
    expect(words.left, 0);
    expect(words.center.dy, closeTo(song.center.dy, 0.01));
    final style = styleOf(tester, 'Full playback + song choice');
    expect(style.color, AppColors.textSoft);
    expect(style.fontSize, 12);
    expect(style.letterSpacing, 0.12);
  });

  testWidgets('PLAYBACK: Pause while it plays, and no song button', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(
        _controls(scope: DeviceScope.playback, playing: true, onPause: () {}),
      ),
    );

    expect(find.text('Play and pause only'), findsOneWidget);
    expect(_button('Pause'), findsOneWidget);
    expect(_button('Play'), findsNothing);
    expect(_button('Choose a song'), findsNothing);
    expect(tester.getRect(_button('Pause')).right, closeTo(350, 0.01));
  });

  testWidgets('each button has its icon', (tester) async {
    await tester.pumpWidget(
      cardPage(_controls(onPlay: () {}, onChooseSong: () {})),
    );
    expect(
      find.descendant(of: _button('Play'), matching: iconNamed('play_14.svg')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _button('Choose a song'),
        matching: iconNamed('music_note_13.svg'),
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(cardPage(_controls(playing: true, onPause: () {})));
    expect(
      find.descendant(
        of: _button('Pause'),
        matching: iconNamed('pause_14.svg'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('SONGS: only Choose a song', (tester) async {
    await tester.pumpWidget(
      cardPage(_controls(scope: DeviceScope.songs, onChooseSong: () {})),
    );

    expect(find.text('Song choice only'), findsOneWidget);
    expect(_button('Play'), findsNothing);
    expect(_button('Pause'), findsNothing);
    expect(_button('Choose a song'), findsOneWidget);
  });

  testWidgets('the buttons call back; without a callback they are pale', (
    tester,
  ) async {
    final taps = <String>[];
    await tester.pumpWidget(
      cardPage(
        _controls(
          onPlay: () => taps.add('play'),
          onChooseSong: () => taps.add('song'),
        ),
      ),
    );
    await tester.tap(_button('Play'));
    await tester.tap(_button('Choose a song'));
    expect(taps, ['play', 'song']);

    await tester.pumpWidget(
      cardPage(_controls(playing: true, onPause: () => taps.add('pause'))),
    );
    await tester.tap(_button('Pause'));
    expect(taps.last, 'pause');
    expect(
      tester.widget<DeviceActionButton>(_button('Choose a song')).onPressed,
      isNull,
    );
    final pale = tester.widget<Opacity>(
      find.descendant(
        of: _button('Choose a song'),
        matching: find.byType(Opacity),
      ),
    );
    expect(pale.opacity, 0.4);
  });

  testWidgets('long words end with … and leave the room of the buttons', (
    tester,
  ) async {
    await tester.pumpWidget(
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 250,
          child: cardPage(_controls(onPlay: () {}, onChooseSong: () {})),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final words = tester.widget<Text>(find.text('Full playback + song choice'));
    expect(words.maxLines, 1);
    expect(words.overflow, TextOverflow.ellipsis);
    expect(
      tester.getRect(find.text('Full playback + song choice')).right,
      closeTo(tester.getRect(_button('Play')).left - 8, 0.01),
    );
  });

  group('the button with the look of Revoke', () {
    testWidgets(
      'raised, corners of 8, a light lift, the icon in the light color',
      (tester) async {
        await tester.pumpWidget(
          cardPage(
            Align(
              alignment: Alignment.topLeft,
              child: DeviceActionButton(
                label: 'Choose a song',
                iconAsset: 'assets/icons/music_note_13.svg',
                onPressed: () {},
              ),
            ),
          ),
        );

        final box =
            tester
                    .widget<DecoratedBox>(
                      find
                          .descendant(
                            of: find.byType(DeviceActionButton),
                            matching: find.byType(DecoratedBox),
                          )
                          .first,
                    )
                    .decoration
                as BoxDecoration;
        expect(box.color, AppColors.surfaceRaised);
        expect(box.borderRadius, BorderRadius.circular(8));
        expect(box.boxShadow, AppShadows.buttonLift);
        final icon = tester.widget<SvgPicture>(iconNamed('music_note_13.svg'));
        expect(
          icon.colorFilter,
          const ColorFilter.mode(AppColors.textPrimary, BlendMode.srcIn),
        );
        final iconRect = tester.getRect(iconNamed('music_note_13.svg'));
        expect(iconRect.left, 12);
        expect(iconRect.height, 11);
        final word = tester.getRect(find.text('Choose a song'));
        expect(word.left, closeTo(iconRect.right + 4, 0.01));
        expect(word.top, 6);
        expect(
          tester.getSize(find.byType(DeviceActionButton)),
          Size(word.right + 12, 28),
        );
        expect(styleOf(tester, 'Choose a song').color, AppColors.textPrimary);
      },
    );

    testWidgets('a screen reader hears its word as a button', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        cardPage(
          Align(
            alignment: Alignment.topLeft,
            child: DeviceActionButton(
              label: 'Pause',
              iconAsset: 'assets/icons/pause_14.svg',
              onPressed: () {},
            ),
          ),
        ),
      );
      expect(
        tester.getSemantics(find.byType(DeviceActionButton)),
        matchesSemantics(
          label: 'Pause',
          isButton: true,
          hasTapAction: true,
          hasEnabledState: true,
          isEnabled: true,
        ),
      );
      semantics.dispose();
    });
  });

  testWidgets('a card with controls: they take the place of Delegate Control', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(
        DeviceCard(
          look: DeviceCardLook.shared,
          name: 'Bob phone',
          line: 'Bob Dylan · Playing Midnight City',
          onDelegate: () {},
          controls: _controls(onPlay: () {}),
        ),
      ),
    );

    expect(find.byType(DelegateControlButton), findsNothing);
    expect(find.byType(DelegateRow), findsNothing);
    final controls = tester.getRect(find.byType(SharedControls));
    expect(controls.top, 100);
    expect(controls.left, 16);
    expect(controls.width, 318);
    expect(tester.getSize(find.byType(DeviceCard)).height, 100 + 4 + 28 + 16);
  });

  testWidgets(
    'the heading of the devices of the friends: its title, no Rescan',
    (tester) async {
      await tester.pumpWidget(
        cardPage(
          const DevicesHeading(
            title: 'Shared with me',
            count: 2,
            onRescan: null,
            rescan: false,
          ),
        ),
      );

      expect(find.text('Shared with me'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.byType(RescanButton), findsNothing);
    },
  );
}
