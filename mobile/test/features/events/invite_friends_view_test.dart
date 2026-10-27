import 'package:app/app/theme/app_colors.dart';
import 'package:app/data/person.dart';
import 'package:app/features/events/invite_friend_row.dart';
import 'package:app/features/events/invite_friends_view.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/empty_state.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The two parts of the sheet *Invite friends* (mini phase 4.18). The numbers come from the Figma
// frame `17:49787`, the sheet `17:53344`: the sentence (Inter Regular 14, a line of 22), 20, the
// search box (48), 20, the rows (72, 12 apart); and, at the bottom, *3 selected* (Inter Regular 12,
// a line of 18), 12, and the big button (52).

const _julian = Person(id: 'u-julian', name: 'Julian K.');
const _sara = Person(id: 'u-sara', name: 'Sara Chen');
const _devon = Person(id: 'u-devon', name: 'Devon Vance');
const _intro = 'Only invited friends can see and vote in this private room.';

Widget _body({
  InviteListPhase phase = InviteListPhase.ready,
  List<Person> friends = const [_julian, _sara, _devon],
  int? totalFriends,
  Set<String> selectedIds = const {},
  String? errorMessage,
  String? problemMessage,
  String query = '',
  ValueChanged<String>? onChanged,
  ValueChanged<Person>? onToggle,
  VoidCallback? onRetry,
  TextEditingController? controller,
}) {
  return SingleChildScrollView(
    child: InviteFriendsBody(
      intro: _intro,
      controller: controller ?? TextEditingController(),
      phase: phase,
      friends: friends,
      totalFriends: totalFriends ?? friends.length,
      selectedIds: selectedIds,
      errorMessage: errorMessage,
      problemMessage: problemMessage,
      query: query,
      onChanged: onChanged,
      onToggle: onToggle,
      onRetry: onRetry,
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the body', () {
    testWidgets(
      'the sentence is Inter Regular 14 with a line of 22, in the soft color',
      (tester) async {
        await tester.pumpWidget(cardPage(_body()));

        final rect = tester.getRect(find.text(_intro));
        expect(rect.top, 0);
        expect(rect.left, 0);
        expect(rect.width, 350);
        // 350 wide: the sentence takes two lines of 22.
        expect(rect.height, 44);
        final style = styleOf(tester, _intro);
        expect(style.fontSize, 14);
        expect(style.fontWeight, FontWeight.w400);
        expect(style.height, closeTo(22 / 14, 0.001));
        expect(style.color, AppColors.textSoft);
      },
    );

    testWidgets(
      'the search box is 20 under the sentence, 48 high, and says Search friends',
      (tester) async {
        await tester.pumpWidget(cardPage(_body()));

        final sentence = tester.getRect(find.text(_intro));
        final box = tester.getRect(find.byType(AppTextField));
        expect(box.top, sentence.bottom + 20);
        expect(box.height, 48);
        expect(find.text('Search friends'), findsOneWidget);
        expect(iconNamed('search.svg'), findsOneWidget);
      },
    );

    testWidgets('the rows are 20 under the search box and 12 apart, 72 high', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_body()));

      final box = tester.getRect(find.byType(AppTextField));
      final rows = [
        for (var i = 0; i < 3; i++)
          tester.getRect(find.byType(InviteFriendRow).at(i)),
      ];
      expect(rows[0].top, box.bottom + 20);
      expect(rows[1].top, rows[0].bottom + 12);
      expect(rows[2].top, rows[1].bottom + 12);
      for (final row in rows) {
        expect(row.height, 72);
        expect(row.width, 350);
      }
      expect(find.text('Julian K.'), findsOneWidget);
      expect(find.text('Sara Chen'), findsOneWidget);
      expect(find.text('Devon Vance'), findsOneWidget);
    });

    testWidgets('the chosen friends have a check, the others do not', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(_body(selectedIds: const {'u-julian', 'u-devon'})),
      );

      final selected = [
        for (final row in tester.widgetList<InviteFriendRow>(
          find.byType(InviteFriendRow),
        ))
          row.selected,
      ];
      expect(selected, [true, false, true]);
      expect(iconNamed('check_14.svg'), findsNWidgets(2));
    });

    testWidgets('a tap on a row gives the friend to onToggle', (tester) async {
      final toggled = <Person>[];
      await tester.pumpWidget(cardPage(_body(onToggle: toggled.add)));

      await tester.tap(find.text('Sara Chen'));

      expect(toggled, [_sara]);
    });

    testWidgets('with no onToggle the rows do nothing', (tester) async {
      await tester.pumpWidget(cardPage(_body()));

      await tester.tap(find.text('Sara Chen'));

      expect(tester.takeException(), isNull);
      final row = tester.widget<InviteFriendRow>(
        find.byType(InviteFriendRow).at(1),
      );
      expect(row.onTap, isNull);
    });

    testWidgets('a friend with a picture address gets that picture', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(
          _body(
            friends: const [
              Person(
                id: 'u-dina',
                name: 'Dina',
                avatarUrl: 'https://example.com/dina.png',
              ),
              _sara,
            ],
          ),
        ),
      );

      final rows = tester
          .widgetList<InviteFriendRow>(find.byType(InviteFriendRow))
          .toList();
      expect(rows[0].image, const NetworkImage('https://example.com/dina.png'));
      expect(rows[1].image, isNull);
    });

    testWidgets('typing in the box calls onChanged', (tester) async {
      final typed = <String>[];
      await tester.pumpWidget(cardPage(_body(onChanged: typed.add)));

      await tester.enterText(find.byType(TextField), 'sa');

      expect(typed, ['sa']);
    });

    testWidgets('while the friends load: a spinner and no row', (tester) async {
      await tester.pumpWidget(
        cardPage(_body(phase: InviteListPhase.loading, friends: const [])),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .semanticsLabel,
        'Loading friends',
      );
      expect(find.byType(InviteFriendRow), findsNothing);
      expect(find.byType(EmptyState), findsNothing);
    });

    testWidgets(
      'a problem: the error banner with Try again, and Try again calls onRetry',
      (tester) async {
        var retries = 0;
        await tester.pumpWidget(
          cardPage(
            _body(
              phase: InviteListPhase.error,
              friends: const [],
              errorMessage: "Can't reach the server.",
              onRetry: () => retries++,
            ),
          ),
        );

        final banner = tester.widget<AppBanner>(find.byType(AppBanner));
        expect(banner.kind, AppBannerKind.error);
        expect(find.text("Can't reach the server."), findsOneWidget);
        await tester.tap(find.text('Try again'));
        expect(retries, 1);
        expect(find.byType(InviteFriendRow), findsNothing);
      },
    );

    testWidgets('an error with no sentence says that something went wrong', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(_body(phase: InviteListPhase.error, friends: const [])),
      );

      expect(find.text('Something went wrong.'), findsOneWidget);
    });

    testWidgets('no friend at all: No friends yet', (tester) async {
      await tester.pumpWidget(cardPage(_body(friends: const [])));

      expect(find.text('No friends yet'), findsOneWidget);
      expect(
        find.text('Add friends in the Friends tab, then invite them here.'),
        findsOneWidget,
      );
      expect(iconNamed('users_40.svg'), findsOneWidget);
      expect(find.byType(InviteFriendRow), findsNothing);
    });

    testWidgets('the search finds nobody: No friends found for that text', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(_body(friends: const [], totalFriends: 3, query: 'zed')),
      );

      expect(find.text('No friends found'), findsOneWidget);
      expect(find.text('Nobody has “zed” in their name.'), findsOneWidget);
      expect(iconNamed('search_x_40.svg'), findsOneWidget);
      expect(find.text('No friends yet'), findsNothing);
    });

    testWidgets(
      'a problem of Send invites is a red banner above the sentence, 20 apart',
      (tester) async {
        await tester.pumpWidget(
          cardPage(
            _body(problemMessage: 'Only the event host can send invites.'),
          ),
        );

        final banner = tester.widget<AppBanner>(find.byType(AppBanner));
        expect(banner.kind, AppBannerKind.error);
        expect(banner.linkLabel, isNull);
        final bannerRect = tester.getRect(find.byType(AppBanner));
        expect(bannerRect.top, 0);
        expect(tester.getRect(find.text(_intro)).top, bannerRect.bottom + 20);
      },
    );

    testWidgets('with no problem there is no banner', (tester) async {
      await tester.pumpWidget(cardPage(_body()));

      expect(find.byType(AppBanner), findsNothing);
    });
  });

  group('the footer', () {
    Widget footer({
      int selectedCount = 3,
      bool isBusy = false,
      VoidCallback? onSend,
    }) {
      return Align(
        alignment: Alignment.topLeft,
        child: InviteFriendsFooter(
          selectedCount: selectedCount,
          isBusy: isBusy,
          onSend: onSend,
        ),
      );
    }

    testWidgets('3 selected: the line and the button have the words of Figma', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(footer(onSend: () {})));

      expect(find.text('3 selected'), findsOneWidget);
      expect(find.text('Send invites (3)'), findsOneWidget);
    });

    testWidgets(
      'the line is Inter Regular 12 with a line of 18 in the soft color; the button is 12 under it and 52 high',
      (tester) async {
        await tester.pumpWidget(cardPage(footer(onSend: () {})));

        final note = tester.getRect(find.text('3 selected'));
        expect(note.height, 18);
        final style = styleOf(tester, '3 selected');
        expect(style.fontSize, 12);
        expect(style.fontWeight, FontWeight.w400);
        expect(style.height, closeTo(18 / 12, 0.001));
        expect(style.color, AppColors.textSoft);
        final button = tester.getRect(find.byType(PrimaryButton));
        expect(button.top, note.bottom + 12);
        expect(button.height, 52);
        expect(button.width, 350);
      },
    );

    testWidgets('a tap on the button calls onSend', (tester) async {
      var sent = 0;
      await tester.pumpWidget(cardPage(footer(onSend: () => sent++)));

      await tester.tap(find.text('Send invites (3)'));

      expect(sent, 1);
    });

    testWidgets(
      'nobody is chosen: the line asks to choose, the button is pale and does nothing',
      (tester) async {
        var sent = 0;
        await tester.pumpWidget(
          cardPage(footer(selectedCount: 0, onSend: () => sent++)),
        );

        expect(find.text('Select the friends to invite.'), findsOneWidget);
        expect(find.text('Send invites'), findsOneWidget);
        expect(find.textContaining('('), findsNothing);
        expect(
          tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
          isNull,
        );
        await tester.tap(find.text('Send invites'));
        expect(sent, 0);
      },
    );

    testWidgets('one friend is chosen: 1 selected, Send invites (1)', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(footer(selectedCount: 1, onSend: () {})),
      );

      expect(find.text('1 selected'), findsOneWidget);
      expect(find.text('Send invites (1)'), findsOneWidget);
    });

    testWidgets(
      'while the invitations are sent: a spinner, and taps do nothing',
      (tester) async {
        var sent = 0;
        await tester.pumpWidget(
          cardPage(footer(isBusy: true, onSend: () => sent++)),
        );

        expect(
          tester.widget<PrimaryButton>(find.byType(PrimaryButton)).isLoading,
          isTrue,
        );
        await tester.tap(find.byType(PrimaryButton), warnIfMissed: false);
        expect(sent, 0);
      },
    );
  });

  group('more checks from the break run (4.18)', () {
    testWidgets(
      'with no totalFriends given, an empty list says No friends yet',
      (tester) async {
        await tester.pumpWidget(
          cardPage(
            SingleChildScrollView(
              child: InviteFriendsBody(
                intro: _intro,
                controller: TextEditingController(),
                phase: InviteListPhase.ready,
              ),
            ),
          ),
        );

        expect(find.text('No friends yet'), findsOneWidget);
      },
    );

    testWidgets(
      'the search box can be cleared with its cross, and does not correct words',
      (tester) async {
        final typed = <String>[];
        final controller = TextEditingController();
        await tester.pumpWidget(
          cardPage(_body(controller: controller, onChanged: typed.add)),
        );
        expect(
          tester.widget<TextField>(find.byType(TextField)).autocorrect,
          isFalse,
        );

        await tester.enterText(find.byType(TextField), 'sa');
        await tester.pump();
        await tester.tap(find.bySemanticsLabel('Clear'));
        await tester.pump();

        expect(controller.text, '');
      },
    );

    testWidgets(
      'the search box, the banner and the sentence use the whole width',
      (tester) async {
        await tester.pumpWidget(cardPage(_body(problemMessage: 'A problem.')));

        expect(tester.getSize(find.byType(AppTextField)).width, 350);
        expect(tester.getSize(find.byType(AppBanner)).width, 350);
      },
    );

    testWidgets(
      'the spinner has 32 above it, under the search box and its 20',
      (tester) async {
        await tester.pumpWidget(
          cardPage(_body(phase: InviteListPhase.loading, friends: const [])),
        );

        final box = tester.getRect(find.byType(AppTextField));
        final spinner = tester.getRect(find.byType(CircularProgressIndicator));
        expect(spinner.top, box.bottom + 20 + 32);
        final body = tester.getRect(find.byType(InviteFriendsBody));
        expect(body.bottom, spinner.bottom + 32);
      },
    );

    testWidgets('the footer button is not busy by default', (tester) async {
      await tester.pumpWidget(
        cardPage(
          Align(
            alignment: Alignment.topLeft,
            child: InviteFriendsFooter(selectedCount: 2, onSend: () {}),
          ),
        ),
      );

      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).isLoading,
        isFalse,
      );
    });

    testWidgets(
      'the line of the footer starts at the left edge, not in the middle',
      (tester) async {
        await tester.pumpWidget(
          cardPage(
            Align(
              alignment: Alignment.topLeft,
              child: InviteFriendsFooter(selectedCount: 3, onSend: () {}),
            ),
          ),
        );

        expect(tester.getRect(find.text('3 selected')).left, 0);
      },
    );
  });

  group('the options of the sheet of a playlist (mini phase 5.16)', () {
    Widget body({
      Widget? leading,
      String? problemMessage,
      List<Person> friends = const [_julian],
      int? totalFriends,
      String? emptyTitle,
      String? emptyMessage,
      String query = '',
    }) {
      final box = TextEditingController();
      addTearDown(box.dispose);
      return cardPage(
        SingleChildScrollView(
          child: InviteFriendsBody(
            intro: _intro,
            controller: box,
            phase: InviteListPhase.ready,
            leading: leading,
            emptyTitle: emptyTitle ?? 'No friends yet',
            emptyMessage:
                emptyMessage ??
                'Add friends in the Friends tab, then invite them here.',
            friends: friends,
            totalFriends: totalFriends ?? friends.length,
            problemMessage: problemMessage,
            query: query,
          ),
        ),
      );
    }

    testWidgets('a leading part comes first, 20 above the sentence', (
      tester,
    ) async {
      await tester.pumpWidget(
        body(leading: const SizedBox(height: 48, child: Text('LEADING'))),
      );

      final leading = tester.getRect(find.text('LEADING'));
      expect(leading.top, 0);
      expect(tester.getRect(find.text(_intro)).top, 48 + 20);
    });

    testWidgets('a problem is above the leading part, 20 apart', (
      tester,
    ) async {
      await tester.pumpWidget(
        body(
          problemMessage: 'It did not work.',
          leading: const SizedBox(height: 48, child: Text('LEADING')),
        ),
      );

      final banner = tester.getRect(find.byType(AppBanner));
      expect(banner.top, 0);
      expect(tester.getRect(find.text('LEADING')).top, banner.bottom + 20);
    });

    testWidgets('with no leading part the sentence is at the top', (
      tester,
    ) async {
      await tester.pumpWidget(body());

      expect(tester.getRect(find.text(_intro)).top, 0);
    });

    testWidgets('own words for the empty state', (tester) async {
      await tester.pumpWidget(
        body(
          friends: const [],
          emptyTitle: 'Everybody is in',
          emptyMessage: 'All your friends are in this playlist.',
        ),
      );

      expect(find.text('Everybody is in'), findsOneWidget);
      expect(
        find.text('All your friends are in this playlist.'),
        findsOneWidget,
      );
      expect(find.text('No friends yet'), findsNothing);
    });

    testWidgets('a search that finds nobody keeps its own words', (
      tester,
    ) async {
      await tester.pumpWidget(
        body(
          friends: const [],
          totalFriends: 2,
          query: 'zed',
          emptyTitle: 'Everybody is in',
          emptyMessage: 'All your friends are in this playlist.',
        ),
      );

      expect(find.text('No friends found'), findsOneWidget);
      expect(find.text('Everybody is in'), findsNothing);
    });

    testWidgets('the footer takes its own words', (tester) async {
      Widget footer(int count) => cardPage(
        Align(
          alignment: Alignment.topLeft,
          child: InviteFriendsFooter(
            selectedCount: count,
            label: 'Add collaborators',
            idleText: 'Select the friends to add.',
            onSend: () {},
          ),
        ),
      );

      await tester.pumpWidget(footer(0));
      expect(find.text('Select the friends to add.'), findsOneWidget);
      expect(find.text('Add collaborators'), findsOneWidget);

      await tester.pumpWidget(footer(3));
      expect(find.text('3 selected'), findsOneWidget);
      expect(find.text('Add collaborators (3)'), findsOneWidget);
      expect(find.text('Select the friends to add.'), findsNothing);
    });

    testWidgets('the footer keeps the words of the invitations by default', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(
          Align(
            alignment: Alignment.topLeft,
            child: InviteFriendsFooter(selectedCount: 0, onSend: () {}),
          ),
        ),
      );

      expect(find.text('Select the friends to invite.'), findsOneWidget);
      expect(find.text('Send invites'), findsOneWidget);
    });
  });
}
