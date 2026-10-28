import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/home/home_page.dart';
import 'package:app/features/offline/cant_reach_server_page.dart';
import 'package:app/features/settings/settings_page.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/secondary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/memory_token_store.dart';
import '../../helpers/pump_app.dart';

// Mini phase 6.5: the page *Can't reach the server* (Figma `17:49434`). A user with a
// saved login lands on it when the backend does not answer the check of the start.

/// The server, which a test turns on and off. While it is off nothing answers; while it
/// is on the fake backend answers (the login of the tests is good).
class _Server {
  _Server() {
    backend
      ..validAccess = fakeLogin.accessToken
      ..validRefresh = fakeLogin.refreshToken;
  }

  final backend = FakeAuthBackend();
  bool up = false;

  /// When set, the next answer waits for it.
  Completer<void>? hold;

  late final adapter = FakeHttpAdapter((options) async {
    final wait = hold;
    if (wait != null) await wait.future;
    if (!up) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'The server is off (a fake, for the test).',
      );
    }
    return backend.adapter.fetch(options, null, null);
  });
}

Future<(_Server, GoRouter)> _start(
  WidgetTester tester, {
  String location = AppRoutes.home,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final server = _Server();
  final router = await pumpApp(
    tester,
    location: location,
    tokenStore: MemoryTokenStore(fakeLogin),
    adapter: server.adapter,
  );
  return (server, router);
}

String _address(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.toString();

PrimaryButton _tryAgain(WidgetTester tester) =>
    tester.widget<PrimaryButton>(find.byType(PrimaryButton));

void main() {
  setUpAll(loadAppFonts);

  group('the look (Figma 17:49434)', () {
    testWidgets(
      'the badge of 96 at 210 from the top, in the middle; a cyan cloud of 40',
      (tester) async {
        await _start(tester);

        expect(find.byType(CantReachServerPage), findsOneWidget);
        final badge = find
            .ancestor(
              of: iconNamed('cloud_off_40.svg'),
              matching: find.byType(DecoratedBox),
            )
            .first;
        expect(tester.getRect(badge), const Rect.fromLTWH(147, 210, 96, 96));
        final decoration =
            tester.widget<DecoratedBox>(badge).decoration as BoxDecoration;
        expect(decoration.shape, BoxShape.circle);
        expect(decoration.color, AppColors.surfaceChip);
        expectSize(tester, iconNamed('cloud_off_40.svg'), 40, 40);
        expect(
          tester.getCenter(iconNamed('cloud_off_40.svg')),
          tester.getCenter(badge),
        );
        expect(
          iconColor(tester, 'cloud_off_40.svg'),
          const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
        );
      },
    );

    testWidgets(
      "the title 24 under the badge: Can't reach the server., the last word in italic and cyan",
      (tester) async {
        await _start(tester);

        final title = find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              widget.text.toPlainText() == "Can't reach the server.",
        );
        final rect = tester.getRect(title);
        expect(rect.top, 210 + 96 + 24);
        expect(rect.height, 36);
        expect(rect.center.dx, closeTo(195, 0.5));
        // The span that the page wrote (Flutter puts it inside one of its own).
        final span =
            tester
                    .widget<Text>(
                      find.byWidgetPredicate(
                        (widget) =>
                            widget is Text &&
                            widget.textSpan?.toPlainText() ==
                                "Can't reach the server.",
                      ),
                    )
                    .textSpan!
                as TextSpan;
        expect(span.style!.fontSize, 28);
        expect(span.style!.fontWeight, FontWeight.w600);
        expect(span.style!.letterSpacing, -0.5);
        // In the middle also when it takes two lines (a narrow phone, big letters).
        expect(
          tester
              .widget<Text>(
                find.byWidgetPredicate(
                  (widget) =>
                      widget is Text &&
                      widget.textSpan?.toPlainText() ==
                          "Can't reach the server.",
                ),
              )
              .textAlign,
          TextAlign.center,
        );
        final word = span.children!.last as TextSpan;
        expect(word.text, 'server.');
        expect(word.style!.fontStyle, FontStyle.italic);
        expect(word.style!.color, AppColors.actionPrimary);
        expect((span.children!.first as TextSpan).style, isNull);
      },
    );

    testWidgets(
      'the sentence 24 under the title: soft, in the middle, 2 lines of 22',
      (tester) async {
        await _start(tester);

        const words =
            'Check your internet connection or the server address in Settings.';
        final rect = tester.getRect(find.text(words));
        expect(rect.top, 330 + 36 + 24);
        expect(rect.height, 44);
        final text = tester.widget<Text>(find.text(words));
        expect(text.textAlign, TextAlign.center);
        expect(text.style!.color, AppColors.textSoft);
        expect(text.style!.fontSize, 14);
      },
    );

    testWidgets(
      'Try again 32 under the sentence (350 x 52), Change server address 12 under it (350 x 50)',
      (tester) async {
        await _start(tester);

        expect(
          tester.getRect(find.byType(PrimaryButton)),
          const Rect.fromLTWH(20, 390 + 44 + 32, 350, 52),
        );
        expect(_tryAgain(tester).label, 'Try again');
        final change = find.byType(SecondaryButton);
        expect(
          tester.getRect(change),
          const Rect.fromLTWH(20, 466 + 52 + 12, 350, 50),
        );
        final button = tester.widget<SecondaryButton>(change);
        expect(
          (button.kind, button.label),
          (SecondaryButtonKind.card, 'Change server address'),
        );
      },
    );

    testWidgets('a screen reader: the title is a heading', (tester) async {
      final handle = tester.ensureSemantics();
      await _start(tester);

      expect(
        tester.getSemantics(find.bySemanticsLabel("Can't reach the server.")),
        isSemantics(isHeader: true),
      );
      handle.dispose();
    });

    testWidgets('a short screen: the page scrolls to its buttons', (
      tester,
    ) async {
      await _start(tester);
      tester.view.physicalSize = const Size(390, 500);
      await tester.pumpAndSettle();

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();

      // At the end of the page: 32 under the last button.
      expect(tester.getRect(find.byType(SecondaryButton)).bottom, 500 - 32);
      expect(tester.takeException(), isNull);
    });
  });

  group('the buttons', () {
    testWidgets(
      'Try again while the server is still off: the button waits, then the page stays',
      (tester) async {
        final (server, router) = await _start(tester);
        final hold = server.hold = Completer<void>();

        await tester.tap(find.text('Try again'));
        await tester.pump();

        expect(_tryAgain(tester).isLoading, isTrue);
        expect(_tryAgain(tester).onPressed, isNull);
        // No splash page meanwhile: the page stays.
        expect(find.byType(CantReachServerPage), findsOneWidget);

        server.hold = null;
        hold.complete();
        await tester.pumpAndSettle();

        expect(find.byType(CantReachServerPage), findsOneWidget);
        expect(_tryAgain(tester).isLoading, isFalse);
        expect(_tryAgain(tester).onPressed, isNotNull);
        expect(_address(router), AppRoutes.cantReachServerFor(AppRoutes.home));
      },
    );

    testWidgets('Try again when the server is back: Home', (tester) async {
      final (server, router) = await _start(tester);

      server.up = true;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(CantReachServerPage), findsNothing);
      expect(_address(router), AppRoutes.home);
    });

    testWidgets(
      'the page the user wanted (a reload on /events) opens when the server is back',
      (tester) async {
        final (server, router) = await _start(
          tester,
          location: AppRoutes.events,
        );
        expect(
          _address(router),
          AppRoutes.cantReachServerFor(AppRoutes.events),
        );

        server.up = true;
        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();

        expect(find.byType(EventsPage), findsOneWidget);
        expect(_address(router), AppRoutes.events);
      },
    );

    testWidgets(
      'Change server address opens Settings, and its arrow comes back here',
      (tester) async {
        final (_, router) = await _start(tester);

        await tester.tap(find.text('Change server address'));
        await tester.pumpAndSettle();
        expect(find.byType(SettingsPage), findsOneWidget);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(CantReachServerPage), findsOneWidget);
        // Settings was put over the page: it still keeps the page that the user
        // wanted.
        expect(_address(router), AppRoutes.cantReachServerFor(AppRoutes.home));
      },
    );
  });
}
