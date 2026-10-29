import 'dart:async';
import 'dart:ui';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/data/my_profile.dart';
import 'package:app/data/my_profile_controller.dart';
import 'package:app/features/home/beacon_card.dart';
import 'package:app/features/home/home_greeting.dart';
import 'package:app/features/home/quick_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The parts of the top of the Home page (mini phase 6.1), 350 wide like in the Figma frame
// `1:779`: the greeting with the chip *Synced* (`1:783`, 350 x 48), the card of a live room
// (`1:797`, 350 x 91) and the three buttons (`1:821`, 350 x 81).

Widget _top(Widget child) =>
    cardPage(Align(alignment: Alignment.topLeft, child: child));

Widget _greeting({String day = 'TUESDAY · 27 OCTOBER', Widget? status}) => _top(
  HomeGreeting(
    day: day,
    greeting: 'Good evening, Maya',
    status: status ?? const SyncChip(),
  ),
);

Widget _beacon({
  String? subtitle = 'Playing: Tom Misch',
  VoidCallback? onJoin,
}) => _top(
  BeaconCard(
    badge: '120 m away',
    title: 'Sunday Rooftop Session',
    subtitle: subtitle,
    onJoin: onJoin,
  ),
);

Finder _chip() => find.byType(SyncChip);

/// A profile that never comes (the link only needs to build).
class _Nobody extends MyProfileController {
  @override
  Future<MyProfile> build() => Completer<MyProfile>().future;
}

void main() {
  setUpAll(loadAppFonts);

  group('the greeting', () {
    testWidgets(
      'is 350 x 48 (the line of the day 16 and the greeting 2 + 30)',
      (tester) async {
        await tester.pumpWidget(_greeting());

        expect(tester.getSize(find.byType(HomeGreeting)), const Size(350, 48));
        expect(tester.getRect(find.text('TUESDAY · 27 OCTOBER')).top, 0);
        expect(tester.getRect(find.text('Good evening, Maya')).top, 18);
        expect(tester.getRect(find.text('Good evening, Maya')).height, 30);
        // A short greeting starts at the left edge too.
        expect(tester.getRect(find.text('Good evening, Maya')).left, 0);
      },
    );

    testWidgets(
      'the day: a green dot of 6, 4 before the words, Inter Medium 12, tracking 0.6, soft',
      (tester) async {
        await tester.pumpWidget(_greeting());

        final dot = find
            .ancestor(
              of: find.byWidgetPredicate(
                (w) =>
                    w is DecoratedBox &&
                    (w.decoration as BoxDecoration).shape == BoxShape.circle &&
                    (w.decoration as BoxDecoration).color ==
                        AppColors.statusSuccess,
              ),
              matching: find.byType(SizedBox),
            )
            .first;
        final dotRect = tester.getRect(dot);
        expect(dotRect.size, const Size(6, 6));
        expect(dotRect.left, 0);
        expect(dotRect.center.dy, 8);
        expect(tester.getRect(find.text('TUESDAY · 27 OCTOBER')).left, 10);
        final style = styleOf(tester, 'TUESDAY · 27 OCTOBER');
        expect(style.fontSize, 12);
        expect(style.fontWeight, FontWeight.w500);
        expect(style.letterSpacing, 0.6);
        expect(style.height, closeTo(16 / 12, 0.001));
        expect(style.color, AppColors.textSoft);
      },
    );

    testWidgets(
      'the greeting: Plus Jakarta Sans Semi Bold 22, a line of 30, tracking -0.55',
      (tester) async {
        await tester.pumpWidget(_greeting());

        final style = styleOf(tester, 'Good evening, Maya');
        expect(style.fontSize, 22);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.letterSpacing, -0.55);
        expect(style.height, closeTo(30 / 22, 0.001));
        expect(style.color, AppColors.textPrimary);
      },
    );

    testWidgets('long words are cut with … on one line, and nothing breaks', (
      tester,
    ) async {
      final long = 'Good evening, ${'Maximilian' * 6}';
      await tester.pumpWidget(
        _top(
          HomeGreeting(
            day: 'WEDNESDAY · ' * 6,
            greeting: long,
            status: const SyncChip(),
          ),
        ),
      );

      final text = tester.widget<Text>(find.text(long));
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      final day = tester.widget<Text>(find.text('WEDNESDAY · ' * 6));
      expect(day.maxLines, 1);
      expect(day.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
      // The chip keeps its place at the right end.
      expect(tester.getRect(_chip()).right, 350);
    });

    testWidgets(
      'the words start at the left edge, and stop 12 before the chip',
      (tester) async {
        final long = 'Good evening, ${'Maximilian' * 6}';
        await tester.pumpWidget(
          _top(
            HomeGreeting(
              day: 'TUESDAY',
              greeting: long,
              status: const SyncChip(),
            ),
          ),
        );

        expect(tester.getRect(find.text(long)).left, 0);
        expect(
          tester.getRect(_chip()).left - tester.getRect(find.text(long)).right,
          closeTo(12, 0.001),
        );
      },
    );

    testWidgets('without a chip the words take the whole width', (
      tester,
    ) async {
      await tester.pumpWidget(
        _top(const HomeGreeting(day: 'TUESDAY', greeting: 'Good evening')),
      );

      expect(_chip(), findsNothing);
      expect(tester.getSize(find.byType(HomeGreeting)).width, 350);
    });
  });

  group('the chip', () {
    testWidgets(
      'is at the right end, in the middle of the 48: 24 high, round, the card color',
      (tester) async {
        await tester.pumpWidget(_greeting());

        final chip = tester.getRect(_chip());
        expect(chip.right, 350);
        expect(chip.height, 24);
        expect(chip.center.dy, 24);
        final box = decorationAround(tester, find.text('Synced'));
        expect(box.color, AppColors.surfaceCard);
        expect(box.borderRadius, BorderRadius.circular(9999));
        expect(box.boxShadow, AppShadows.subtle);
      },
    );

    testWidgets(
      'Synced: the green signal of 11.67 x 8.25, 6 before the word, 10 at the sides',
      (tester) async {
        await tester.pumpWidget(_greeting());

        final icon = tester.getRect(iconNamed('synced_12.svg'));
        expectSize(tester, iconNamed('synced_12.svg'), 11.6667, 8.25417);
        final word = tester.getRect(find.text('Synced'));
        final chip = tester.getRect(_chip());
        expect(icon.left - chip.left, closeTo(10, 0.01));
        expect(word.left - icon.right, closeTo(6, 0.01));
        expect(chip.right - word.right, closeTo(10, 0.01));
        expect(
          iconColor(tester, 'synced_12.svg'),
          const ColorFilter.mode(AppColors.statusSuccess, BlendMode.srcIn),
        );
        final style = styleOf(tester, 'Synced');
        expect(style.fontSize, 12);
        expect(style.fontWeight, FontWeight.w500);
        expect(style.letterSpacing, 0.24);
        expect(style.height, closeTo(16 / 12, 0.001));
        expect(style.color, AppColors.textPrimary);
      },
    );

    testWidgets('Offline: the word and the muted signal', (tester) async {
      await tester.pumpWidget(
        _greeting(status: const SyncChip(state: SyncState.offline)),
      );

      expect(find.text('Offline'), findsOneWidget);
      expect(find.text('Synced'), findsNothing);
      expect(
        iconColor(tester, 'synced_12.svg'),
        const ColorFilter.mode(AppColors.textMuted, BlendMode.srcIn),
      );
    });

    testWidgets('a screen reader hears what the chip means, in one node', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_greeting());
      expect(find.bySemanticsLabel('Synced with the server'), findsOneWidget);

      await tester.pumpWidget(
        _greeting(status: const SyncChip(state: SyncState.offline)),
      );
      expect(
        find.bySemanticsLabel('Offline: the server cannot be reached'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets(
      'the chip is a node of its own, also under a parent with words',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          cardPage(
            SizedBox(
              width: 350,
              height: 200,
              child: Semantics(
                label: 'The page',
                child: const Align(
                  alignment: Alignment.topLeft,
                  child: SyncChip(),
                ),
              ),
            ),
          ),
        );

        final node = tester.getSemantics(
          find.bySemanticsLabel('Synced with the server'),
        );
        expect(node.rect.size, tester.getSize(_chip()));
        handle.dispose();
      },
    );

    testWidgets('alone, the chip is as wide as its words (not the whole row)', (
      tester,
    ) async {
      await tester.pumpWidget(_top(const SyncChip()));

      expect(tester.getSize(_chip()).width, lessThan(100));
    });
  });

  group('the card of a live room', () {
    testWidgets(
      'is 350 x 91: the card color, corners of 12, the shadow of a floating thing',
      (tester) async {
        await tester.pumpWidget(_beacon());

        expect(tester.getSize(find.byType(BeaconCard)), const Size(350, 91));
        final box =
            tester
                    .widget<DecoratedBox>(
                      find
                          .descendant(
                            of: find.byType(BeaconCard),
                            matching: find.byType(DecoratedBox),
                          )
                          .first,
                    )
                    .decoration
                as BoxDecoration;
        expect(box.color, AppColors.surfaceCard);
        expect(box.borderRadius, BorderRadius.circular(12));
        expect(box.boxShadow, AppShadows.floating);
      },
    );

    testWidgets(
      'the cyan glow: a disc of 112 in the teal tint, blurred 12, 24 out at the bottom right',
      (tester) async {
        await tester.pumpWidget(_beacon());

        final blur = find.descendant(
          of: find.byType(BeaconCard),
          matching: find.byType(ImageFiltered),
        );
        expect(
          tester.widget<ImageFiltered>(blur).imageFilter,
          ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        );
        final disc = tester.getRect(
          find.descendant(of: blur, matching: find.byType(SizedBox)).first,
        );
        expect(
          disc,
          const Rect.fromLTWH(350 - 112 + 24, 91 - 112 + 24, 112, 112),
        );
        final color =
            (tester
                        .widget<DecoratedBox>(
                          find.descendant(
                            of: blur,
                            matching: find.byType(DecoratedBox),
                          ),
                        )
                        .decoration
                    as BoxDecoration)
                .color;
        expect(color, AppColors.surfaceTealTint);
        final discBox =
            tester
                    .widget<DecoratedBox>(
                      find.descendant(
                        of: blur,
                        matching: find.byType(DecoratedBox),
                      ),
                    )
                    .decoration
                as BoxDecoration;
        expect(discBox.shape, BoxShape.circle);
        // The card cuts what goes out of it.
        expect(
          find.ancestor(of: blur, matching: find.byType(ClipRRect)),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'the square: 44 at (16, 16), the raised color, corners of 8, the cyan sound bars of 18 x 20',
      (tester) async {
        await tester.pumpWidget(_beacon());

        final icon = iconNamed('waveform_17.svg');
        expectSize(tester, icon, 18, 20);
        final square = decorationAround(tester, icon);
        expect(square.color, AppColors.surfaceRaised);
        expect(square.borderRadius, BorderRadius.circular(8));
        expect(
          tester.getRect(
            find.ancestor(of: icon, matching: find.byType(SizedBox)).first,
          ),
          const Rect.fromLTWH(16, 16, 44, 44),
        );
        expect(tester.getCenter(icon), const Offset(38, 38));
        expect(
          iconColor(tester, 'waveform_17.svg'),
          const ColorFilter.mode(AppColors.accentCyan, BlendMode.srcIn),
        );
      },
    );

    testWidgets(
      'the badge: 16 after the square, capital letters, Inter Semi Bold 10, the deep green',
      (tester) async {
        await tester.pumpWidget(_beacon());

        final badge = find.text('120 M AWAY');
        expect(badge, findsOneWidget);
        final box = decorationAround(tester, badge);
        expect(box.color, AppColors.surfaceSuccessDeep);
        expect(box.borderRadius, BorderRadius.circular(4));
        final pill = tester.getRect(
          find.ancestor(of: badge, matching: find.byType(DecoratedBox)).first,
        );
        expect(pill.left, 16 + 44 + 16);
        expect(pill.top, 16);
        expect(pill.height, 19);
        expect(tester.getRect(badge).left - pill.left, 6);
        final style = styleOf(tester, '120 M AWAY');
        expect(style.fontSize, 10);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.letterSpacing, 0.25);
        expect(style.height, closeTo(15 / 10, 0.001));
        expect(style.color, AppColors.textSuccessSoft);
        // Live Beacon: 6 after the badge, Inter Medium 12, soft.
        final live = tester.getRect(find.text('Live Beacon'));
        expect(live.left - pill.right, 6);
        expect(styleOf(tester, 'Live Beacon').color, AppColors.textSoft);
        expect(styleOf(tester, 'Live Beacon').fontWeight, FontWeight.w500);
        expect(styleOf(tester, 'Live Beacon').letterSpacing, 0.24);
        expect(styleOf(tester, 'Live Beacon').height, closeTo(16 / 12, 0.001));
        expect(tester.getRect(find.text('Live Beacon')).height, 16);
      },
    );

    testWidgets(
      'the name 2 under the badge (Semi Bold 14, line 20) and the line under it (Regular 12, line 18, soft)',
      (tester) async {
        await tester.pumpWidget(_beacon());

        final title = tester.getRect(find.text('Sunday Rooftop Session'));
        expect(title.top, 16 + 19 + 2);
        expect(title.height, 20);
        final sub = tester.getRect(find.text('Playing: Tom Misch'));
        expect(sub.top, title.bottom);
        expect(sub.height, 18);
        final t = styleOf(tester, 'Sunday Rooftop Session');
        expect(t.fontSize, 14);
        expect(t.fontWeight, FontWeight.w600);
        expect(t.letterSpacing, 0.14);
        final s = styleOf(tester, 'Playing: Tom Misch');
        expect(s.fontSize, 12);
        expect(s.fontWeight, FontWeight.w400);
        expect(s.letterSpacing, 0.12);
        expect(s.color, AppColors.textSoft);
      },
    );

    testWidgets('long words are cut with … on one line and Join stays', (
      tester,
    ) async {
      final long = 'Sunday Rooftop Session ' * 5;
      await tester.pumpWidget(
        _top(BeaconCard(badge: 'Live now', title: long, subtitle: long)),
      );

      for (final text in tester.widgetList<Text>(find.text(long))) {
        expect(text.maxLines, 1);
        expect(text.overflow, TextOverflow.ellipsis);
      }
      expect(tester.takeException(), isNull);
      expect(find.text('Join'), findsOneWidget);
    });

    testWidgets(
      'the name and the line under it start 16 after the square (x 76)',
      (tester) async {
        await tester.pumpWidget(_beacon());

        expect(tester.getRect(find.text('Sunday Rooftop Session')).left, 76);
        expect(tester.getRect(find.text('Playing: Tom Misch')).left, 76);
      },
    );

    testWidgets('a long name stops 6 before Join', (tester) async {
      final long = 'Sunday Rooftop Session ' * 5;
      await tester.pumpWidget(_top(BeaconCard(badge: 'Live now', title: long)));

      final join = find
          .ancestor(of: find.text('Join'), matching: find.byType(DecoratedBox))
          .first;
      expect(
        tester.getRect(join).left - tester.getRect(find.text(long)).right,
        6,
      );
    });

    testWidgets(
      'a long badge leaves less room to Live Beacon, which is cut with …',
      (tester) async {
        await tester.pumpWidget(
          _top(
            const BeaconCard(badge: 'Live now · 1234 km away', title: 'Room'),
          ),
        );

        final text = tester.widget<Text>(find.text('Live Beacon'));
        expect(text.maxLines, 1);
        expect(text.overflow, TextOverflow.ellipsis);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'no line under the name: the card keeps the square (16 + 44 + 16)',
      (tester) async {
        await tester.pumpWidget(_beacon(subtitle: null));

        expect(tester.getSize(find.byType(BeaconCard)).height, 76);
        expect(find.text('Playing: Tom Misch'), findsNothing);
      },
    );

    testWidgets(
      'Join: at the top right (16 inside), 32 high, cyan, corners of 8, the small glow',
      (tester) async {
        await tester.pumpWidget(_beacon(onJoin: () {}));

        final button = find
            .ancestor(
              of: find.text('Join'),
              matching: find.byType(DecoratedBox),
            )
            .first;
        final rect = tester.getRect(button);
        expect(rect.right, 350 - 16);
        expect(rect.top, 16);
        expect(rect.height, 32);
        final box =
            tester.widget<DecoratedBox>(button).decoration as BoxDecoration;
        expect(box.color, AppColors.actionPrimary);
        expect(box.borderRadius, BorderRadius.circular(8));
        expect(box.boxShadow, AppShadows.createButtonGlow);
        expect(tester.getRect(find.text('Join')).left - rect.left, 14);
        expect(
          rect.right - tester.getRect(iconNamed('arrow_right_9.svg')).right,
          closeTo(14, 0.01),
        );
        expect(
          tester.getRect(iconNamed('arrow_right_9.svg')).left -
              tester.getRect(find.text('Join')).right,
          closeTo(4, 0.01),
        );
        expectSize(tester, iconNamed('arrow_right_9.svg'), 9.33333, 9.33333);
        final style = styleOf(tester, 'Join');
        expect(style.fontSize, 12);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.letterSpacing, 0.24);
        expect(style.color, AppColors.textOnPrimary);
        expect(
          iconColor(tester, 'arrow_right_9.svg'),
          const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
        );
      },
    );

    testWidgets('a tap on Join calls onJoin', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_beacon(onJoin: () => taps++));

      await tester.tap(find.text('Join'));

      expect(taps, 1);
    });

    testWidgets(
      'a screen reader hears Join and the name of the room, as a button of its own',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(_beacon(onJoin: () {}));

        // The words inside the button are not a second node.
        expect(find.bySemanticsLabel('Join'), findsNothing);
        expect(
          tester.getSemantics(
            find.bySemanticsLabel('Join Sunday Rooftop Session'),
          ),
          isSemantics(
            label: 'Join Sunday Rooftop Session',
            isButton: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      },
    );
  });

  group('the host of the card (mini phase 8.5)', () {
    testWidgets(
      'a host name gives the line Hosted by, in the style of the line '
      'it replaces, and replaces the subtitle',
      (tester) async {
        await tester.pumpWidget(
          _top(
            const BeaconCard(
              badge: 'Live now',
              title: 'Room',
              subtitle: 'Not this one',
              hostName: 'Maya',
            ),
          ),
        );

        expect(find.text('Not this one'), findsNothing);
        final text = tester.widget<Text>(find.text('Hosted by Maya'));
        expect(text.style!.color, AppColors.textSoft);
        expect(text.style!.letterSpacing, 0.12);
        expect(text.maxLines, 1);
        expect(text.overflow, TextOverflow.ellipsis);
        // Without an id the name is not a link: no cyan, nothing to tap.
        expect(text.textSpan, isNull);
      },
    );

    testWidgets('with an id the name is cyan and the line is a link', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          // A link reads who the user is (it opens the Profile tab for the user).
          overrides: [myProfileProvider.overrideWith(_Nobody.new)],
          child: _top(
            const BeaconCard(
              badge: 'Live now',
              title: 'Room',
              hostName: 'Maya',
              hostId: 'u-maya',
            ),
          ),
        ),
      );

      final text = tester.widget<Text>(find.text('Hosted by Maya'));
      final spans = (text.textSpan! as TextSpan).children!.cast<TextSpan>();
      expect(spans.map((span) => span.text), ['Hosted by ', 'Maya']);
      expect(spans.last.style!.color, AppColors.accentCyan);
    });

    testWidgets('without a host name the subtitle is as it was', (
      tester,
    ) async {
      await tester.pumpWidget(
        _top(
          const BeaconCard(
            badge: 'Live now',
            title: 'Room',
            subtitle: 'Playing: Borderline',
          ),
        ),
      );

      expect(find.text('Playing: Borderline'), findsOneWidget);
    });
  });

  group('the three buttons', () {
    Widget actions({
      VoidCallback? onJoin,
      VoidCallback? onCreate,
      VoidCallback? onPlaylist,
    }) => _top(
      QuickActions(
        onJoinEvent: onJoin,
        onCreateRoom: onCreate,
        onNewPlaylist: onPlaylist,
      ),
    );

    Finder tile(String label) => find
        .ancestor(of: find.text(label), matching: find.byType(Material))
        .first;

    testWidgets('three tiles 4 apart, as wide as each other, 81 high', (
      tester,
    ) async {
      await tester.pumpWidget(actions());

      const width = (350 - 8) / 3;
      expect(
        tester.getRect(tile('Join Event')),
        const Rect.fromLTWH(0, 0, width, 81),
      );
      expect(
        tester.getRect(tile('Create Room')),
        const Rect.fromLTWH(width + 4, 0, width, 81),
      );
      expect(
        tester.getRect(tile('New Playlist')),
        const Rect.fromLTWH(2 * (width + 4), 0, width, 81),
      );
    });

    testWidgets('a tile: the chip color with corners of 12', (tester) async {
      await tester.pumpWidget(actions());

      for (final label in ['Join Event', 'Create Room', 'New Playlist']) {
        final material = tester.widget<Material>(tile(label));
        expect(material.color, AppColors.surfaceChip, reason: label);
        expect(material.borderRadius, BorderRadius.circular(12), reason: label);
      }
    });

    testWidgets(
      'the rounds: 36, 12 from the top; the words 6 under them, Inter Medium 12, line 15',
      (tester) async {
        await tester.pumpWidget(actions());

        for (final label in ['Join Event', 'Create Room', 'New Playlist']) {
          final round = find
              .descendant(of: tile(label), matching: find.byType(SizedBox))
              .first;
          final rect = tester.getRect(round);
          final tileRect = tester.getRect(tile(label));
          expect(rect.size, const Size(36, 36), reason: label);
          expect(rect.top, 12, reason: label);
          expect(
            rect.center.dx,
            closeTo(tileRect.center.dx, 0.01),
            reason: label,
          );
          final word = tester.getRect(find.text(label));
          expect(word.top, rect.bottom + 6, reason: label);
          expect(word.height, 15, reason: label);
          expect(
            word.center.dx,
            closeTo(tileRect.center.dx, 0.5),
            reason: label,
          );
          final style = styleOf(tester, label);
          expect(style.fontSize, 12, reason: label);
          expect(style.fontWeight, FontWeight.w500, reason: label);
          expect(style.letterSpacing, 0.24, reason: label);
          expect(style.color, AppColors.textPrimary, reason: label);
        }
      },
    );

    testWidgets(
      'Create Room has the cyan round with a glow; the two others the raised color',
      (tester) async {
        await tester.pumpWidget(actions());

        BoxDecoration roundOf(String icon) =>
            decorationAround(tester, iconNamed(icon));
        expect(roundOf('circle_plus_15.svg').color, AppColors.actionPrimary);
        expect(
          roundOf('circle_plus_15.svg').boxShadow,
          AppShadows.quickActionGlow,
        );
        expect(roundOf('circle_plus_15.svg').shape, BoxShape.circle);
        for (final icon in ['door_14.svg', 'list_plus_14.svg']) {
          expect(roundOf(icon).color, AppColors.surfaceRaised, reason: icon);
          expect(roundOf(icon).boxShadow, isNull, reason: icon);
          expect(roundOf(icon).shape, BoxShape.circle, reason: icon);
        }
      },
    );

    testWidgets(
      'the icons: a cyan door of 13.5, a dark plus of 15, a light cyan list of 14.25 x 10.5',
      (tester) async {
        await tester.pumpWidget(actions());

        expectSize(tester, iconNamed('door_14.svg'), 13.5, 13.5);
        expectSize(tester, iconNamed('circle_plus_15.svg'), 15, 15);
        expectSize(tester, iconNamed('list_plus_14.svg'), 14.25, 10.5);
        expect(
          iconColor(tester, 'door_14.svg'),
          const ColorFilter.mode(AppColors.accentCyan, BlendMode.srcIn),
        );
        expect(
          iconColor(tester, 'circle_plus_15.svg'),
          const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
        );
        expect(
          iconColor(tester, 'list_plus_14.svg'),
          const ColorFilter.mode(AppColors.statusWarning, BlendMode.srcIn),
        );
      },
    );

    testWidgets('each tile calls its own function', (tester) async {
      final taps = <String>[];
      await tester.pumpWidget(
        actions(
          onJoin: () => taps.add('join'),
          onCreate: () => taps.add('create'),
          onPlaylist: () => taps.add('playlist'),
        ),
      );

      await tester.tap(find.text('Join Event'));
      await tester.tap(find.text('Create Room'));
      await tester.tap(find.text('New Playlist'));
      // The free part of a tile counts too.
      await tester.tapAt(
        tester.getRect(tile('Join Event')).topLeft + const Offset(4, 4),
      );

      expect(taps, ['join', 'create', 'playlist', 'join']);
    });

    testWidgets('a screen reader hears three buttons with their words', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        actions(onJoin: () {}, onCreate: () {}, onPlaylist: () {}),
      );

      for (final label in ['Join Event', 'Create Room', 'New Playlist']) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(label: label, isButton: true, hasTapAction: true),
          reason: label,
        );
      }
      handle.dispose();
    });

    testWidgets(
      'long words are cut with … and nothing breaks on a narrow phone',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 200,
                  child: QuickActions(onJoinEvent: () {}),
                ),
              ),
            ),
          ),
        );

        final text = tester.widget<Text>(find.text('New Playlist'));
        expect(text.maxLines, 1);
        expect(text.overflow, TextOverflow.ellipsis);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
