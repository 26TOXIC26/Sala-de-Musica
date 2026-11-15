import 'dart:async';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/data/friends_data.dart';
import 'package:app/data/friendship.dart';
import 'package:app/data/person.dart';
import 'package:app/data/user_profile.dart';
import 'package:app/features/friends/find_people_view.dart';
import 'package:app/features/friends/person_card.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_tab_bar.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/small_pill_button.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The tab Find people (mini phase 2.15). The numbers come from the Figma frame "Music
// Room — Find people" (`17:49097`), 390 wide: the view starts at (20, 84).

UserProfile _profile(
  String id,
  String name, {
  String bio = '',
  List<String> genres = const [],
}) {
  return UserProfile(
    person: Person(id: id, name: name),
    publicBio: bio,
    genres: genres,
  );
}

final _julian = _profile(
  'u-julian',
  'Julian K.',
  bio: 'Soul and funk',
  genres: ['Soul', 'Jazz'],
);
final _sara = _profile('u-sara', 'Sara Chen', genres: ['Pop']);
final _devon = _profile('u-devon', 'Devon Vance');
final _elena = _profile('u-elena', 'Elena Rostova');
final _hal = _profile('u-hal', 'Hal Moreno');

Friendship _row(
  String id,
  String personId,
  FriendshipStatus status, {
  bool iAmSender = true,
}) {
  return Friendship(
    id: id,
    person: Person(id: personId, name: personId),
    status: status,
    iAmSender: iAmSender,
  );
}

/// Holds the friendships like the page does: a call to [onAdd] changes them.
class _Harness {
  _Harness({FriendsData? friends, this.search, this.onAdd})
    : friends = ValueNotifier(friends ?? const FriendsData([]));

  final ValueNotifier<FriendsData> friends;
  final List<String> searches = [];
  final List<Person> added = [];
  final List<Friendship> accepted = [];
  final List<int> tabs = [];
  final List<Person> opened = [];

  Future<List<UserProfile>> Function(String query)? search;
  Future<void> Function(Person person)? onAdd;

  Future<List<UserProfile>> _search(String query) {
    searches.add(query);
    return search == null ? Future.value([_julian, _sara]) : search!(query);
  }

  Future<void> _add(Person person) async {
    added.add(person);
    if (onAdd != null) {
      await onAdd!(person);
      return;
    }
    friends.value = friends.value.withRow(
      _row('new-${person.id}', person.id, FriendshipStatus.pending),
    );
  }

  Future<void> _accept(Friendship request) async {
    accepted.add(request);
    friends.value = friends.value.withStatus(
      request.id,
      FriendshipStatus.accepted,
    );
  }
}

Future<void> _open(WidgetTester tester, _Harness harness) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 84, 20, 32),
          child: ValueListenableBuilder<FriendsData>(
            valueListenable: harness.friends,
            builder: (context, data, child) => FindPeopleView(
              friends: data,
              search: harness._search,
              onAdd: harness._add,
              onAccept: harness._accept,
              onTabSelected: harness.tabs.add,
              onOpenPerson: harness.opened.add,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Types in the box, and waits for the search to run and its answer.
Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump();
}

Finder get _snack => find.byType(SnackBar);

void main() {
  setUpAll(loadAppFonts);

  group('the places (Figma 17:49097)', () {
    testWidgets('the tabs: Find people is the open one, with the numbers', (
      tester,
    ) async {
      final harness = _Harness(
        friends: FriendsData([
          _row('1', 'a', FriendshipStatus.accepted),
          _row('2', 'b', FriendshipStatus.pending, iAmSender: false),
        ]),
      );
      await _open(tester, harness);

      expect(
        tester.getRect(find.byType(AppTabBar)),
        const Rect.fromLTWH(20, 84, 350, 30),
      );
      final bar = tester.widget<AppTabBar>(find.byType(AppTabBar));
      expect(bar.labels, ['Friends 1', 'Requests 1', 'Sent', 'Find people']);
      expect(bar.selectedIndex, 3);
    });

    testWidgets('the search box is 20 under the tabs: 350 x 48, the magnifier, '
        'and the hint', (tester) async {
      await _open(tester, _Harness());

      expect(
        tester.getRect(find.byType(AppTextField)),
        const Rect.fromLTWH(20, 134, 350, 48),
      );
      final field = tester.widget<AppTextField>(find.byType(AppTextField));
      expect(field.hintText, 'Search by name or email');
      expect(field.leadingIconAsset, 'assets/icons/search.svg');
      expect(field.clearable, isTrue);
      expect(field.textInputAction, TextInputAction.search);
      expect(field.autocorrect, isFalse);
    });

    testWidgets('the cards are 20 under the box, 350 wide, 12 apart (120 '
        'with a button)', (tester) async {
      await _open(tester, _Harness());

      await _type(tester, 'a');

      final cards = find.byType(PersonCard);
      expect(cards, findsNWidgets(2));
      expect(
        tester.getRect(cards.at(0)),
        const Rect.fromLTWH(20, 202, 350, 120),
      );
      expect(
        tester.getRect(cards.at(1)),
        const Rect.fromLTWH(20, 334, 350, 120),
      );
    });

    testWidgets('a card with a pill is 114 high', (tester) async {
      final harness = _Harness(
        friends: FriendsData([
          _row('1', 'u-julian', FriendshipStatus.accepted),
        ]),
      );
      await _open(tester, harness);

      await _type(tester, 'a');

      expect(tester.getSize(find.byType(PersonCard).first).height, 114);
      expect(tester.getSize(find.byType(PersonCard).last).height, 120);
    });

    testWidgets('the genres, the bio and the name are in the card', (
      tester,
    ) async {
      await _open(tester, _Harness());

      await _type(tester, 'a');

      expect(find.text('Julian K.'), findsOneWidget);
      expect(find.text('Soul and funk'), findsOneWidget);
      expect(find.text('Soul'), findsOneWidget);
      expect(find.text('Jazz'), findsOneWidget);
      expect(find.text('Pop'), findsOneWidget);
    });
  });

  group('before a search', () {
    testWidgets('the box is empty: one muted line, and no call', (
      tester,
    ) async {
      final harness = _Harness();
      await _open(tester, harness);
      await tester.pump(const Duration(seconds: 1));

      final line = find.text('Search for people by name or email.');
      expect(line, findsOneWidget);
      expect(tester.widget<Text>(line).style!.color, AppColors.textMuted);
      expect(tester.widget<Text>(line).textAlign, TextAlign.center);
      expect(harness.searches, isEmpty);
      expect(find.byType(PersonCard), findsNothing);
    });

    testWidgets('spaces only count as nothing', (tester) async {
      final harness = _Harness();
      await _open(tester, harness);

      await _type(tester, '   ');

      expect(harness.searches, isEmpty);
      expect(find.text('Search for people by name or email.'), findsOneWidget);
    });
  });

  group('the search', () {
    testWidgets('it waits until the user stops typing for 400 ms', (
      tester,
    ) async {
      final harness = _Harness();
      await _open(tester, harness);

      await tester.enterText(find.byType(TextField), 'ju');
      await tester.pump(const Duration(milliseconds: 399));
      expect(harness.searches, isEmpty);

      await tester.pump(const Duration(milliseconds: 2));
      expect(harness.searches, ['ju']);
    });

    testWidgets('typing again restarts the wait: only the last text is '
        'searched', (tester) async {
      final harness = _Harness();
      await _open(tester, harness);

      await tester.enterText(find.byType(TextField), 'j');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(find.byType(TextField), 'ju');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(find.byType(TextField), 'jul');
      await tester.pump(const Duration(milliseconds: 450));

      expect(harness.searches, ['jul']);
    });

    testWidgets('the spaces around the text are cut', (tester) async {
      final harness = _Harness();
      await _open(tester, harness);

      await _type(tester, '  jul  ');

      expect(harness.searches, ['jul']);
    });

    testWidgets('the search key searches at once (no wait)', (tester) async {
      final harness = _Harness();
      await _open(tester, harness);

      await tester.enterText(find.byType(TextField), 'jul');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();

      expect(harness.searches, ['jul']);
      // The wait that was running is over: no second search comes.
      await tester.pump(const Duration(seconds: 1));
      expect(harness.searches, ['jul']);
    });

    testWidgets('the search key with an empty box does nothing', (
      tester,
    ) async {
      final harness = _Harness();
      await _open(tester, harness);

      await tester.tap(find.byType(TextField));
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();

      expect(harness.searches, isEmpty);
    });

    testWidgets('while it waits: a cyan spinner "Searching", and no old '
        'results', (tester) async {
      final answer = Completer<List<UserProfile>>();
      final harness = _Harness(search: (query) => answer.future);
      await _open(tester, harness);

      await _type(tester, 'a');

      final spinner = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(spinner.color, AppColors.accentCyan);
      expect(spinner.semanticsLabel, 'Searching');
      expect(find.byType(PersonCard), findsNothing);

      answer.complete([_julian]);
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(PersonCard), findsOneWidget);
    });

    testWidgets('nobody found: one muted line', (tester) async {
      final harness = _Harness(search: (query) async => []);
      await _open(tester, harness);

      await _type(tester, 'zzz');

      final line = find.text('No people match your search.');
      expect(line, findsOneWidget);
      expect(tester.widget<Text>(line).style!.color, AppColors.textMuted);
    });

    testWidgets('a late answer of an older search is dropped', (tester) async {
      final slow = Completer<List<UserProfile>>();
      final harness = _Harness(
        search: (query) => query == 'ju' ? slow.future : Future.value([_sara]),
      );
      await _open(tester, harness);

      await _type(tester, 'ju');
      await _type(tester, 'sa');
      expect(find.text('Sara Chen'), findsOneWidget);

      slow.complete([_julian]);
      // (The answer sets the state in a microtask: wait for the next redraw.)
      await tester.pumpAndSettle();

      expect(find.text('Sara Chen'), findsOneWidget);
      expect(find.text('Julian K.'), findsNothing);
    });

    testWidgets('a late problem of an older search is dropped too', (
      tester,
    ) async {
      final slow = Completer<List<UserProfile>>();
      final harness = _Harness(
        search: (query) => query == 'ju' ? slow.future : Future.value([_sara]),
      );
      await _open(tester, harness);

      await _type(tester, 'ju');
      await _type(tester, 'sa');
      slow.completeError(Exception('late'));
      await tester.pumpAndSettle();

      expect(find.byType(AppBanner), findsNothing);
      expect(find.text('Sara Chen'), findsOneWidget);
    });

    testWidgets('emptying the box (the x) drops the answer that is still '
        'on its way and shows the first line again', (tester) async {
      final slow = Completer<List<UserProfile>>();
      final harness = _Harness(search: (query) => slow.future);
      await _open(tester, harness);
      await _type(tester, 'ju');

      await tester.tap(find.bySemanticsLabel('Clear'));
      await tester.pump();
      expect(find.text('Search for people by name or email.'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      slow.complete([_julian]);
      await tester.pump();

      expect(find.byType(PersonCard), findsNothing);
      expect(find.text('Search for people by name or email.'), findsOneWidget);
    });

    testWidgets('typing nothing after a search clears the results', (
      tester,
    ) async {
      final harness = _Harness();
      await _open(tester, harness);
      await _type(tester, 'a');
      expect(find.byType(PersonCard), findsNWidgets(2));

      await tester.enterText(find.byType(TextField), '');
      await tester.pump();

      expect(find.byType(PersonCard), findsNothing);
      expect(find.text('Search for people by name or email.'), findsOneWidget);
    });

    testWidgets('leaving the tab while the wait runs: no search, no error', (
      tester,
    ) async {
      final harness = _Harness();
      await _open(tester, harness);
      await tester.enterText(find.byType(TextField), 'ju');
      await tester.pump(const Duration(milliseconds: 100));

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));

      expect(harness.searches, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('leaving the tab while the answer is on its way: no error', (
      tester,
    ) async {
      final slow = Completer<List<UserProfile>>();
      final harness = _Harness(search: (query) => slow.future);
      await _open(tester, harness);
      await _type(tester, 'ju');

      await tester.pumpWidget(const SizedBox());
      slow.complete([_julian]);
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });

  group('when the search fails', () {
    testWidgets('the banner with the sentence of the problem and Try '
        'again', (tester) async {
      final harness = _Harness(
        search: (query) async => throw const ApiException(
          kind: ApiErrorKind.noNetwork,
          message: 'Can\'t reach the server.',
        ),
      );
      await _open(tester, harness);

      await _type(tester, 'ju');

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.error);
      expect(banner.message, 'Can\'t reach the server.');
      expect(banner.linkLabel, 'Try again');
      expect(find.byType(PersonCard), findsNothing);
    });

    testWidgets('Try again searches the same text again', (tester) async {
      var fail = true;
      final harness = _Harness(
        search: (query) async {
          if (fail) {
            throw const ApiException(
              kind: ApiErrorKind.server,
              message: 'The server had a problem.',
            );
          }
          return [_julian];
        },
      );
      await _open(tester, harness);
      await _type(tester, 'ju');
      fail = false;

      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump();

      expect(harness.searches, ['ju', 'ju']);
      expect(find.byType(AppBanner), findsNothing);
      expect(find.text('Julian K.'), findsOneWidget);
    });

    testWidgets('a new search after a problem replaces the banner', (
      tester,
    ) async {
      var fail = true;
      final harness = _Harness(
        search: (query) async {
          if (fail) throw Exception('boom');
          return [_sara];
        },
      );
      await _open(tester, harness);
      await _type(tester, 'ju');
      expect(find.byType(AppBanner), findsOneWidget);
      fail = false;

      await _type(tester, 'sa');

      expect(find.byType(AppBanner), findsNothing);
      expect(find.text('Sara Chen'), findsOneWidget);
    });
  });

  group('the button of each card', () {
    FriendsData rows() => FriendsData([
      _row('1', 'u-julian', FriendshipStatus.accepted),
      _row('2', 'u-sara', FriendshipStatus.pending),
      _row('3', 'u-devon', FriendshipStatus.pending, iAmSender: false),
      _row('4', 'u-elena', FriendshipStatus.rejected, iAmSender: false),
      _row('5', 'u-hal', FriendshipStatus.rejected),
    ]);

    testWidgets('a friend: the green pill "Friends"', (tester) async {
      final harness = _Harness(
        friends: rows(),
        search: (query) async => [_julian],
      );
      await _open(tester, harness);

      await _type(tester, 'a');

      expect(find.byType(SmallPillButton), findsNothing);
      final pill = tester.widget<StatusPill>(find.byType(StatusPill).last);
      expect(pill.text, 'Friends');
      expect(pill.background, AppColors.surfaceSuccessTint);
    });

    testWidgets('a request that the user sent: the pill "Request sent" with '
        'a clock, in the chip color', (tester) async {
      final harness = _Harness(
        friends: rows(),
        search: (query) async => [_sara],
      );
      await _open(tester, harness);

      await _type(tester, 'a');

      final pill = tester.widget<StatusPill>(
        find.ancestor(
          of: find.text('Request sent'),
          matching: find.byType(StatusPill),
        ),
      );
      expect(pill.background, AppColors.surfaceChip);
      expect(pill.color, AppColors.textSoft);
      expect(pill.leading, isA<StatusPillIcon>());
      expect(
        (pill.leading! as StatusPillIcon).asset,
        'assets/icons/clock_3_12.svg',
      );
      expect(find.byType(SmallPillButton), findsNothing);
    });

    testWidgets('a request that the person refused: the pill "Request '
        'declined" with an x, not "Request sent", and no button', (
      tester,
    ) async {
      final harness = _Harness(
        friends: rows(),
        search: (query) async => [_hal],
      );
      await _open(tester, harness);

      await _type(tester, 'a');

      expect(find.text('Request sent'), findsNothing);
      final pill = tester.widget<StatusPill>(
        find.ancestor(
          of: find.text('Request declined'),
          matching: find.byType(StatusPill),
        ),
      );
      expect(pill.background, AppColors.surfaceError);
      expect(pill.color, AppColors.textError);
      expect((pill.leading! as StatusPillIcon).asset, 'assets/icons/x.svg');
      expect(find.byType(SmallPillButton), findsNothing);
    });

    testWidgets('a person who asked the user: the button Accept (cyan)', (
      tester,
    ) async {
      final harness = _Harness(
        friends: rows(),
        search: (query) async => [_devon],
      );
      await _open(tester, harness);
      await _type(tester, 'a');

      final button = tester.widget<SmallPillButton>(
        find.byType(SmallPillButton),
      );
      expect(button.label, 'Accept');
      expect(button.kind, SmallPillKind.primary);

      await tester.tap(find.text('Accept'));
      await tester.pump();

      expect(harness.accepted.single.id, '3');
      // The person is a friend now: the pill replaces the button.
      expect(find.text('Friends'), findsWidgets);
      expect(find.byType(SmallPillButton), findsNothing);
    });

    testWidgets('a person who was refused by the user: Add friend (the user '
        'can ask them)', (tester) async {
      final harness = _Harness(
        friends: rows(),
        search: (query) async => [_elena],
      );
      await _open(tester, harness);

      await _type(tester, 'a');

      final button = tester.widget<SmallPillButton>(
        find.byType(SmallPillButton),
      );
      expect(button.label, 'Add friend');
      expect(button.kind, SmallPillKind.outline);
    });

    testWidgets('Add friend: the person is asked, and the card says Request '
        'sent at once', (tester) async {
      final harness = _Harness();
      await _open(tester, harness);
      await _type(tester, 'a');
      expect(find.text('Add friend'), findsNWidgets(2));

      await tester.tap(find.text('Add friend').first);
      await tester.pump();

      expect(harness.added.map((p) => p.id), ['u-julian']);
      expect(find.text('Request sent'), findsOneWidget);
      expect(find.text('Add friend'), findsOneWidget);
      expect(harness.friends.value.sent.single.person.id, 'u-julian');
    });

    testWidgets('the button is pale while the backend answers, and a second '
        'tap does nothing', (tester) async {
      final answer = Completer<void>();
      final harness = _Harness(onAdd: (person) => answer.future);
      await _open(tester, harness);
      await _type(tester, 'a');

      await tester.tap(find.text('Add friend').first);
      await tester.pump();

      final buttons = tester.widgetList<SmallPillButton>(
        find.byType(SmallPillButton),
      );
      expect(buttons.first.onPressed, isNull);
      expect(buttons.last.onPressed, isNotNull);
      await tester.tap(find.text('Add friend').first, warnIfMissed: false);
      await tester.pump();
      expect(harness.added, hasLength(1));
      // Even a second call of the same button (two taps before the redraw) sends
      // nothing: the card knows that it waits.
      final press = tester
          .widget<SmallPillButton>(find.byType(SmallPillButton).last)
          .onPressed!;
      press();
      press();
      await tester.pump();
      expect(harness.added.map((p) => p.id), ['u-julian', 'u-sara']);

      answer.complete();
      await tester.pump();
      expect(
        tester
            .widget<SmallPillButton>(find.byType(SmallPillButton).first)
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('a refusal: a snack bar with the sentence, and the button '
        'is back', (tester) async {
      final harness = _Harness(
        onAdd: (person) async => throw const ApiException(
          kind: ApiErrorKind.server,
          message: 'The server had a problem. Try again later.',
        ),
      );
      await _open(tester, harness);
      await _type(tester, 'a');

      await tester.tap(find.text('Add friend').first);
      await tester.pump();
      await tester.pump();

      expect(_snack, findsOneWidget);
      expect(
        find.descendant(
          of: _snack,
          matching: find.text('The server had a problem. Try again later.'),
        ),
        findsOneWidget,
      );
      expect(find.text('Add friend'), findsNWidgets(2));
      expect(find.text('Request sent'), findsNothing);
    });

    testWidgets('an answer that comes after the tab is left: no error', (
      tester,
    ) async {
      final answer = Completer<void>();
      final harness = _Harness(onAdd: (person) => answer.future);
      await _open(tester, harness);
      await _type(tester, 'a');
      await tester.tap(find.text('Add friend').first);
      await tester.pump();

      await tester.pumpWidget(const SizedBox());
      answer.completeError(Exception('late'));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });

  group('the tabs', () {
    testWidgets('a tap on another tab tells which one', (tester) async {
      final harness = _Harness();
      await _open(tester, harness);

      await tester.tap(find.text('Sent'));
      await tester.pump();
      await tester.tap(find.text('Friends 0'));
      await tester.pump();

      expect(harness.tabs, [2, 0]);
    });
  });

  group('for a screen reader', () {
    testWidgets(
      'the x and the buttons are buttons, and the card says the name and '
      'the bio',
      (tester) async {
        final handle = tester.ensureSemantics();
        final harness = _Harness();
        await _open(tester, harness);
        await _type(tester, 'a');

        expect(find.bySemanticsLabel('Clear'), findsOneWidget);
        expect(find.bySemanticsLabel('Add friend'), findsNWidgets(2));
        expect(
          find.bySemanticsLabel('Julian K., Soul and funk'),
          findsOneWidget,
        );
        handle.dispose();
      },
    );
  });

  group('a tap on a card (it opens the profile of the person)', () {
    testWidgets('calls onOpenPerson with that person', (tester) async {
      final harness = _Harness();
      await _open(tester, harness);
      await _type(tester, 'a');

      await tester.tap(find.text('Sara Chen'));
      await tester.pump();

      expect(harness.opened.map((p) => p.id), ['u-sara']);
      expect(harness.added, isEmpty);
    });

    testWidgets('Add friend does not open the profile', (tester) async {
      final harness = _Harness();
      await _open(tester, harness);
      await _type(tester, 'a');

      await tester.tap(find.text('Add friend').first);
      await tester.pump();

      expect(harness.added, hasLength(1));
      expect(harness.opened, isEmpty);
    });
  });
}
