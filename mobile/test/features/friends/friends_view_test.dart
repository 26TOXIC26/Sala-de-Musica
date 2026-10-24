import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/data/person.dart';
import 'package:app/features/friends/friends_view.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/app_tab_bar.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/empty_state.dart';
import 'package:app/shared/widgets/person_row.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The places of the Friends page (mini phase 2.11). The numbers come from the Figma
// frames "Music Room — Friends" (`17:48989`) and "Music Room — Friends (empty)"
// (`17:49185`), 390 wide. The view starts at (20, 84): 64 for the top bar and 20
// above the tabs. (The top bar is tested with the page.)

/// The friends of the Figma frame (the look tests use them).
const sampleFriends = [
  Person(id: 'sample-1', name: 'Julian K.'),
  Person(id: 'sample-2', name: 'Sara Chen'),
  Person(id: 'sample-3', name: 'Devon Vance'),
  Person(id: 'sample-4', name: 'Elena Rostova'),
  Person(id: 'sample-5', name: 'Marcus'),
];

/// Shows the view where the page puts it: 20 from the edges, 84 from the top.
Future<void> _open(
  WidgetTester tester, {
  List<Person> friends = sampleFriends,
  int friendsCount = 12,
  int? requestsCount = 2,
  VoidCallback? onFindPeople,
  ValueChanged<Person>? onOpenPerson,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 84, 20, 32),
          child: FriendsView(
            friends: friends,
            friendsCount: friendsCount,
            requestsCount: requestsCount,
            onFindPeople: onFindPeople ?? () {},
            onOpenPerson: onOpenPerson,
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the list (Figma 17:48989)', () {
    testWidgets('the tabs are 84 from the top, and the first one is open', (
      tester,
    ) async {
      await _open(tester);

      final tabs = tester.getRect(find.byType(AppTabBar));
      expect(tabs, const Rect.fromLTWH(20, 84, 350, 30));
      final bar = tester.widget<AppTabBar>(find.byType(AppTabBar));
      expect(bar.labels, ['Friends 12', 'Requests 2', 'Sent', 'Find people']);
      expect(bar.selectedIndex, 0);
      expect(
        tester.widget<Text>(find.text('Friends 12')).style!.color,
        AppColors.accentCyan,
      );
    });

    testWidgets('the search box is 20 under the tabs: 350 x 48, with the '
        'magnifier and "Search friends"', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(AppTextField)),
        const Rect.fromLTWH(20, 134, 350, 48),
      );
      final field = tester.widget<AppTextField>(find.byType(AppTextField));
      expect(field.leadingIconAsset, 'assets/icons/search.svg');
      expect(field.hintText, 'Search friends');
      expect(field.label, isNull);
      expect(field.textInputAction, TextInputAction.search);
      expect(field.autocorrect, isFalse);
      expect(find.text('Search friends'), findsOneWidget);
    });

    testWidgets('the rows are 350 x 76, 12 apart, the first one 20 under the '
        'search box', (tester) async {
      await _open(tester);

      final rows = find.byType(PersonRow);
      expect(rows, findsNWidgets(5));
      for (var index = 0; index < 5; index++) {
        expect(
          tester.getRect(rows.at(index)),
          Rect.fromLTWH(20, 202.0 + 88 * index, 350, 76),
          reason: 'row $index',
        );
      }
    });

    testWidgets('the names are the ones of the friends, in order', (
      tester,
    ) async {
      await _open(tester);

      final names = [
        for (final row in tester.widgetList<PersonRow>(find.byType(PersonRow)))
          row.name,
      ];
      expect(names, [
        'Julian K.',
        'Sara Chen',
        'Devon Vance',
        'Elena Rostova',
        'Marcus',
      ]);
    });

    testWidgets('a person with an address has the picture, a person without '
        'one has the person icon', (tester) async {
      await _open(
        tester,
        friends: const [
          Person(id: 'a', name: 'Ann', avatarUrl: 'https://x.test/ann.png'),
          Person(id: 'b', name: 'Ben'),
        ],
        friendsCount: 2,
      );

      final avatars = tester
          .widgetList<AppAvatar>(find.byType(AppAvatar))
          .toList();
      expect((avatars[0].image! as NetworkImage).url, 'https://x.test/ann.png');
      expect(avatars[1].image, isNull);
    });

    testWidgets('no number of requests: the tab says only "Requests"', (
      tester,
    ) async {
      await _open(tester, requestsCount: null);

      expect(
        tester.widget<AppTabBar>(find.byType(AppTabBar)).labels[1],
        'Requests',
      );
    });

    testWidgets('the number of the tab Friends is the one that the page '
        'gives (it can be more than the rows)', (tester) async {
      await _open(tester, friendsCount: 3);

      expect(
        tester.widget<AppTabBar>(find.byType(AppTabBar)).labels.first,
        'Friends 3',
      );
    });

    testWidgets('the user can type in the search box', (tester) async {
      await _open(tester);

      await tester.enterText(find.byType(TextField), 'Sara');
      await tester.pump();

      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Sara',
      );
    });

    testWidgets('one friend: one row, no gap under it', (tester) async {
      await _open(
        tester,
        friends: const [Person(id: 'a', name: 'Ann')],
        friendsCount: 1,
      );

      expect(find.byType(PersonRow), findsOneWidget);
      expect(find.byType(EmptyState), findsNothing);
    });
  });

  group('the empty state (Figma 17:49185)', () {
    testWidgets('the tabs stay, there is no search box, and the empty state is '
        '56 under the tabs', (tester) async {
      await _open(tester, friends: const [], friendsCount: 0);

      expect(find.byType(AppTabBar), findsOneWidget);
      expect(find.byType(AppTextField), findsNothing);
      expect(find.byType(PersonRow), findsNothing);
      // 84 + 30 + 56 = 170, and it is 350 x 336.
      expect(
        tester.getRect(find.byType(EmptyState)),
        const Rect.fromLTWH(20, 170, 350, 336),
      );
    });

    testWidgets('it says No friends yet, with the sentence and the button '
        'Find people', (tester) async {
      await _open(tester, friends: const [], friendsCount: 0);

      expect(find.text('No friends yet'), findsOneWidget);
      expect(find.text('Find people who like the same music.'), findsOneWidget);
      expect(find.widgetWithText(PrimaryButton, 'Find people'), findsOneWidget);
      final state = tester.widget<EmptyState>(find.byType(EmptyState));
      expect(state.iconAsset, 'assets/icons/users_40.svg');
    });

    testWidgets('the button is 52 high at (20, 410)', (tester) async {
      await _open(tester, friends: const [], friendsCount: 0);

      expect(
        tester.getRect(find.byType(PrimaryButton)),
        const Rect.fromLTWH(20, 410, 350, 52),
      );
    });

    testWidgets('a tap on the button calls onFindPeople', (tester) async {
      var taps = 0;
      await _open(
        tester,
        friends: const [],
        friendsCount: 0,
        onFindPeople: () => taps++,
      );

      await tester.tap(find.byType(PrimaryButton));

      expect(taps, 1);
    });
  });

  group('the search box', () {
    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump();
    }

    List<String> names(WidgetTester tester) => [
      for (final row in tester.widgetList<PersonRow>(find.byType(PersonRow)))
        row.name,
    ];

    testWidgets('a part of a name, whatever the case, keeps the friends that '
        'have it', (tester) async {
      await _open(tester);

      await type(tester, 'ELE');
      expect(names(tester), ['Elena Rostova']);
      await type(tester, 'AR');
      expect(names(tester), ['Sara Chen', 'Marcus']);
    });

    testWidgets('the spaces around the text do not count', (tester) async {
      await _open(tester);

      await type(tester, '  marcus ');

      expect(names(tester), ['Marcus']);
    });

    testWidgets('the rows that stay come up: the first one is where the first '
        'row was', (tester) async {
      await _open(tester);

      await type(tester, 'Marcus');

      expect(
        tester.getRect(find.byType(PersonRow)),
        const Rect.fromLTWH(20, 202, 350, 76),
      );
    });

    testWidgets('an empty box shows everybody again', (tester) async {
      await _open(tester);
      await type(tester, 'Marcus');

      await type(tester, '');

      expect(names(tester), hasLength(5));
    });

    testWidgets('the x of the box empties it and shows everybody again', (
      tester,
    ) async {
      await _open(tester);
      await type(tester, 'Marcus');
      expect(names(tester), hasLength(1));

      await tester.tap(find.bySemanticsLabel('Clear'));
      await tester.pump();

      expect(names(tester), hasLength(5));
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        '',
      );
    });

    testWidgets('nobody found: one muted line under the box, and the tabs and '
        'the box stay', (tester) async {
      await _open(tester);

      await type(tester, 'zzz');

      expect(find.byType(PersonRow), findsNothing);
      final line = find.text('No friends match your search.');
      expect(line, findsOneWidget);
      expect(tester.widget<Text>(line).style!.color, AppColors.textMuted);
      expect(tester.widget<Text>(line).textAlign, TextAlign.center);
      expect(find.byType(AppTabBar), findsOneWidget);
      expect(find.byType(AppTextField), findsOneWidget);
      expect(find.byType(EmptyState), findsNothing);
    });

    testWidgets('the number in the tab is the number of friends, not of the '
        'rows that are shown', (tester) async {
      await _open(tester, friendsCount: 5);

      await type(tester, 'Marcus');

      expect(
        tester.widget<AppTabBar>(find.byType(AppTabBar)).labels.first,
        'Friends 5',
      );
    });

    testWidgets('no line of "no friends match" when there are rows', (
      tester,
    ) async {
      await _open(tester);

      expect(find.text('No friends match your search.'), findsNothing);
    });
  });

  group('a tap on a friend (it opens the profile of the friend)', () {
    testWidgets('calls onOpenPerson with that friend', (tester) async {
      final opened = <Person>[];
      await _open(tester, onOpenPerson: opened.add);

      await tester.tap(find.text('Sara Chen'));
      await tester.pump();

      expect(opened, [sampleFriends[1]]);
    });

    testWidgets('after a search the row that stays is the one that opens', (
      tester,
    ) async {
      final opened = <Person>[];
      await _open(tester, onOpenPerson: opened.add);
      await tester.enterText(find.byType(TextField), 'Marcus');
      await tester.pump();

      // (The text is also in the box: tap the one in the row.)
      await tester.tap(find.byType(PersonRow));
      await tester.pump();

      expect(opened, [sampleFriends[4]]);
    });

    testWidgets('without onOpenPerson a row does nothing', (tester) async {
      await _open(tester);

      await tester.tap(find.text('Sara Chen'));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });
}
