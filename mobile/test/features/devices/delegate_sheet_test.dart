import 'dart:async';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/devices_controller.dart';
import 'package:app/data/token_store.dart';
import 'package:app/features/devices/delegate_sheet.dart';
import 'package:app/features/events/invite_friend_row.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_segmented_control.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/memory_token_store.dart';
import '../../helpers/pump_app.dart';

// The sheet Delegate Control (mini phase 7.4): what the friend may do, the friends of
// the user, and Give control.

const _login = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');

/// Opens the sheet for the device of [backend] (registered first), on a page with a
/// button; gives what the sheet closed with when it closes.
Future<Completer<bool?>> _open(
  WidgetTester tester,
  FakeAuthBackend backend, {
  List<Map<String, Object?>> delegations = const [],
}) async {
  backend.devices = [
    deviceRow(id: 'd-1', name: 'Kitchen HomePod', delegations: delegations),
  ];
  final closed = Completer<bool?>();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
        clientInfoProvider.overrideWithValue(fakeClientInfo),
        httpClientAdapterProvider.overrideWithValue(backend.adapter),
        tokenStoreProvider.overrideWithValue(MemoryTokenStore(_login)),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: Consumer(
          builder: (context, ref, _) {
            final devices = ref.watch(devicesProvider).value;
            return Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: devices == null
                      ? null
                      : () async => closed.complete(
                          await showDelegateSheet(context, devices.first),
                        ),
                  child: const Text('Open'),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  return closed;
}

PrimaryButton _give(WidgetTester tester) =>
    tester.widget<PrimaryButton>(find.byType(PrimaryButton));

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the title, the sentence, the three choices and the friends', (
    tester,
  ) async {
    await _open(tester, FakeAuthBackend());

    expect(find.text('Delegate Control'), findsOneWidget);
    expect(
      find.text('Choose a friend and what they may do on Kitchen HomePod.'),
      findsOneWidget,
    );
    final choices = tester.widget<AppSegmentedControl>(
      find.byType(AppSegmentedControl),
    );
    expect(choices.labels, ['Play & pause', 'Songs', 'Full']);
    // The smallest control first.
    expect(choices.selectedIndex, 0);
    expect(find.text('Play and pause only'), findsOneWidget);
    expect(find.text('WHAT THEY MAY DO'), findsOneWidget);
    expect(find.text('FRIEND'), findsOneWidget);
    // The accepted friends of the user (not the pending or rejected requests).
    expect(
      tester
          .widgetList<InviteFriendRow>(find.byType(InviteFriendRow))
          .map((row) => row.name),
      ['Bob Dylan', 'dina Lopez'],
    );
    expect(
      tester
          .widgetList<InviteFriendRow>(find.byType(InviteFriendRow))
          .last
          .image,
      const NetworkImage('https://example.com/dina.png'),
    );
    expect(_give(tester).onPressed, isNull, reason: 'nobody is chosen');
  });

  testWidgets('the places and the colors of the parts', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await _open(tester, FakeAuthBackend());

    // Shorter than Figma's sheets: it is 744 high, like them.
    expect(
      tester.getRect(find.byType(DelegateSheet)).height,
      closeTo(744, 0.01),
    );
    final scroll = tester.getRect(
      find.descendant(
        of: find.byType(DelegateSheet),
        matching: find.byType(Scrollable),
      ),
    );
    final sentence = tester.getRect(
      find.text('Choose a friend and what they may do on Kitchen HomePod.'),
    );
    expect(sentence.left, 20);
    expect(sentence.top, scroll.top + 12);
    final label = tester.getRect(find.text('WHAT THEY MAY DO'));
    expect(label.top, sentence.bottom + 24);
    expect(label.left, 20);
    final choices = tester.getRect(find.byType(AppSegmentedControl));
    expect(choices.top, label.bottom + 8);
    expect(choices.left, 20);
    expect(choices.right, 370);
    final words = tester.getRect(find.text('Play and pause only'));
    expect(words.top, choices.bottom + 8);
    final friendLabel = tester.getRect(find.text('FRIEND'));
    expect(friendLabel.top, words.bottom + 24);
    expect(friendLabel.left, 20);
    expect(words.left, 20);
    final rows = find.byType(InviteFriendRow);
    expect(tester.getRect(rows.first).top, friendLabel.bottom + 8);
    expect(
      tester.getRect(rows.at(1)).top,
      tester.getRect(rows.first).bottom + 8,
    );
    expect(tester.getRect(rows.first).left, 20);
    expect(tester.getRect(rows.first).right, 370);
    // The words are soft, the labels too.
    Color colorOf(String text) =>
        tester.widget<Text>(find.text(text)).style!.color!;
    expect(
      colorOf('Choose a friend and what they may do on Kitchen HomePod.'),
      AppColors.textSoft,
    );
    expect(colorOf('Play and pause only'), AppColors.textSoft);
    expect(colorOf('WHAT THEY MAY DO'), AppColors.textSoft);
    expect(colorOf('FRIEND'), AppColors.textSoft);
  });

  testWidgets(
    'on a short screen the parts scroll, and end 20 above the button',
    (tester) async {
      tester.view.physicalSize = const Size(390, 560);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await _open(tester, FakeAuthBackend());

      final scroll = find.descendant(
        of: find.byType(DelegateSheet),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scroll).position;
      expect(position.maxScrollExtent, greaterThan(0));
      position.jumpTo(position.maxScrollExtent);
      await tester.pump();

      // The last friend, its space of 8, then 20 to the end of the scrolled part.
      final last = tester.getRect(find.byType(InviteFriendRow).last);
      expect(
        last.bottom + 8 + 20,
        closeTo(tester.getRect(scroll).bottom, 0.01),
      );
    },
  );

  testWidgets('while the friends load: a spinner', (tester) async {
    final wait = Completer<void>();
    final backend = FakeAuthBackend()
      ..friendshipsAnswer = (options) =>
          wait.future.then((_) => jsonAnswer('[]', 200));
    final closed = Completer<bool?>();
    backend.devices = [deviceRow(id: 'd-1', name: 'Kitchen HomePod')];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
          clientInfoProvider.overrideWithValue(fakeClientInfo),
          httpClientAdapterProvider.overrideWithValue(backend.adapter),
          tokenStoreProvider.overrideWithValue(MemoryTokenStore(_login)),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Consumer(
            builder: (context, ref, _) {
              final devices = ref.watch(devicesProvider).value;
              return Scaffold(
                body: TextButton(
                  onPressed: devices == null
                      ? null
                      : () async => closed.complete(
                          await showDelegateSheet(context, devices.first),
                        ),
                  child: const Text('Open'),
                ),
              );
            },
          ),
        ),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.tap(find.text('Open'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.bySemanticsLabel('Loading your friends'), findsOneWidget);
    wait.complete();
    await tester.pumpAndSettle();
    expect(find.text('No friends yet. Add friends first.'), findsOneWidget);
  });

  testWidgets('a refusal shows its banner 16 above the sentence', (
    tester,
  ) async {
    final backend = FakeAuthBackend();
    await _open(tester, backend);
    backend.deviceChangeAnswer = (options) async =>
        jsonAnswer('{"error": "Nope."}', 403);

    await tester.tap(find.text('Bob Dylan'));
    await tester.pump();
    await tester.tap(find.text('Give control'));
    await tester.pumpAndSettle();

    final sentence = tester.getRect(
      find.text('Choose a friend and what they may do on Kitchen HomePod.'),
    );
    expect(tester.getRect(find.byType(AppBanner)).bottom + 16, sentence.top);
  });

  testWidgets('each choice says what it allows', (tester) async {
    await _open(tester, FakeAuthBackend());

    await tester.tap(find.text('Songs'));
    await tester.pump();
    expect(find.text('Song choice only'), findsOneWidget);
    await tester.tap(find.text('Full'));
    await tester.pump();
    expect(find.text('Full playback + song choice'), findsOneWidget);
    expect(
      tester
          .widget<AppSegmentedControl>(find.byType(AppSegmentedControl))
          .selectedIndex,
      2,
    );
  });

  testWidgets('a tap chooses one friend; a second tap takes it back', (
    tester,
  ) async {
    await _open(tester, FakeAuthBackend());

    await tester.tap(find.text('Bob Dylan'));
    await tester.pump();
    InviteFriendRow row(String name) => tester
        .widgetList<InviteFriendRow>(find.byType(InviteFriendRow))
        .firstWhere((row) => row.name == name);
    expect(row('Bob Dylan').selected, isTrue);
    expect(_give(tester).onPressed, isNotNull);

    await tester.tap(find.text('dina Lopez'));
    await tester.pump();
    expect(row('Bob Dylan').selected, isFalse);
    expect(row('dina Lopez').selected, isTrue);

    await tester.tap(find.text('dina Lopez'));
    await tester.pump();
    expect(row('dina Lopez').selected, isFalse);
    expect(_give(tester).onPressed, isNull);
  });

  testWidgets('a friend who has the control already shows it', (tester) async {
    await _open(
      tester,
      FakeAuthBackend(),
      delegations: [delegationRow('u-bob', 'Bob Dylan', 'SONGS')],
    );

    expect(find.text('Bob Dylan · Song choice only'), findsOneWidget);
    expect(find.text('dina Lopez'), findsOneWidget);
  });

  testWidgets('Give control: the backend gets the friend and the scope, the '
      'sheet closes with true', (tester) async {
    final backend = FakeAuthBackend();
    final closed = await _open(tester, backend);

    await tester.tap(find.text('Full'));
    await tester.tap(find.text('dina Lopez'));
    await tester.pump();
    await tester.tap(find.text('Give control'));
    await tester.pumpAndSettle();

    expect(await closed.future, isTrue);
    expect(backend.deviceChanges, ['POST devices/d-1/delegate/']);
    final given = (backend.devices.first['delegations']! as List).single as Map;
    expect(given['scope'], 'FULL');
    expect((given['user'] as Map)['id'], 'u-dina');
    expect(find.byType(DelegateSheet), findsNothing);
  });

  testWidgets('while it is sent: a spinner, and nothing can be changed', (
    tester,
  ) async {
    final wait = Completer<void>();
    final backend = FakeAuthBackend();
    final closed = await _open(tester, backend);
    backend.deviceChangeAnswer = (options) => wait.future.then(
      (_) => jsonAnswer(
        '{"user": {"id": "u-bob", "display_name": "Bob Dylan"}, "scope": "PLAYBACK"}',
        201,
      ),
    );

    await tester.tap(find.text('Bob Dylan'));
    await tester.pump();
    await tester.tap(find.text('Give control'));
    await tester.pump();

    expect(_give(tester).isLoading, isTrue);
    expect(
      tester
          .widget<AppSegmentedControl>(find.byType(AppSegmentedControl))
          .onSelected,
      isNull,
    );
    expect(
      tester
          .widgetList<InviteFriendRow>(find.byType(InviteFriendRow))
          .every((row) => row.onTap == null),
      isTrue,
    );
    wait.complete();
    await tester.pumpAndSettle();
    expect(await closed.future, isTrue);
  });

  testWidgets('a refusal of the backend: its sentence at the top, the choices '
      'stay', (tester) async {
    final backend = FakeAuthBackend();
    await _open(tester, backend);
    backend.deviceChangeAnswer = (options) async => jsonAnswer(
      '{"user_id": ["You can give the control only to an accepted friend."]}',
      400,
    );

    await tester.tap(find.text('Bob Dylan'));
    await tester.pump();
    await tester.tap(find.text('Give control'));
    await tester.pumpAndSettle();

    expect(find.byType(DelegateSheet), findsOneWidget);
    final banner = tester.widget<AppBanner>(find.byType(AppBanner));
    expect(banner.kind, AppBannerKind.error);
    expect(
      banner.message,
      'You can give the control only to an accepted friend.',
    );
    expect(
      tester
          .widgetList<InviteFriendRow>(find.byType(InviteFriendRow))
          .firstWhere((row) => row.name == 'Bob Dylan')
          .selected,
      isTrue,
    );
    expect(_give(tester).isLoading, isFalse);
    // The banner is above the sentence.
    expect(
      tester.getRect(find.byType(AppBanner)).bottom,
      lessThan(
        tester
            .getRect(
              find.text(
                'Choose a friend and what they may do on Kitchen HomePod.',
              ),
            )
            .top,
      ),
    );
  });

  testWidgets('no friend yet: a short note and nothing to give', (
    tester,
  ) async {
    final backend = FakeAuthBackend()..friendships = [];
    await _open(tester, backend);

    expect(find.text('No friends yet. Add friends first.'), findsOneWidget);
    expect(find.byType(InviteFriendRow), findsNothing);
    expect(_give(tester).onPressed, isNull);
  });

  testWidgets('friends that cannot be loaded: the banner and Try again', (
    tester,
  ) async {
    var off = true;
    final backend = FakeAuthBackend();
    backend.friendshipsAnswer = (options) async {
      if (off) return _serverIsOff(options);
      return jsonAnswer('[]', 200);
    };
    await _open(tester, backend);

    final banner = tester.widget<AppBanner>(find.byType(AppBanner));
    expect(banner.linkLabel, 'Try again');
    expect(find.byType(InviteFriendRow), findsNothing);
    off = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.byType(AppBanner), findsNothing);
    expect(find.text('No friends yet. Add friends first.'), findsOneWidget);
  });
}
