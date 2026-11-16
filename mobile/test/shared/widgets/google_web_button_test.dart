import 'dart:async';

import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/google_rendered_button.dart';
import 'package:app/shared/widgets/google_web_button.dart';
import 'package:app/shared/widgets/social_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_google_sign_in_service.dart';
import '../../helpers/load_fonts.dart';

// The Google button of the web (mini phase 1.20). The tests are not the web, so
// the button that Google draws is a stand-in (`renderedGoogleButtonKey`).

/// Our own button: what is shown until Google is ready.
const _fallback = SocialButton(
  provider: SocialProvider.google,
  onPressed: null,
);

Widget _page(GoogleWebSignIn web, {double width = 169}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: GoogleWebButton(web: web, fallback: _fallback),
        ),
      ),
    ),
  );
}

GoogleWebSignIn _web(
  FakeGoogleSignInService google, {
  ValueChanged<String>? onToken,
}) {
  return GoogleWebSignIn(
    ready: google.ready,
    tokens: google.tokens,
    onToken: onToken ?? (_) {},
  );
}

final _button = find.byKey(renderedGoogleButtonKey);

void main() {
  setUpAll(loadAppFonts);

  group('the button', () {
    test('outside the web the button of Google is a stand-in, with the key '
        'that the tests look for', () {
      final stand = renderedGoogleButton(123);

      expect(stand.key, renderedGoogleButtonKey);
      expect((stand as SizedBox).width, 123);
    });

    testWidgets('own button until Google is ready, then the button of Google, '
        '169 wide and 48 high', (tester) async {
      final ready = Completer<void>();
      final google = FakeGoogleSignInService(ready: ready.future);
      await tester.pumpWidget(_page(_web(google)));

      expect(find.text('Google'), findsOneWidget);
      expect(_button, findsNothing);

      ready.complete();
      await tester.pump();

      expect(find.text('Google'), findsNothing);
      expect(_button, findsOneWidget);
      expect(tester.getSize(_button).width, 169);
      expect(tester.getSize(find.byType(GoogleWebButton)).height, 48);
    });

    testWidgets('own button when Google cannot start', (tester) async {
      final ready = Completer<void>();
      final google = FakeGoogleSignInService(ready: ready.future);
      await tester.pumpWidget(_page(_web(google)));

      ready.completeError(StateError('no network'));
      await tester.pump();

      expect(find.text('Google'), findsOneWidget);
      expect(_button, findsNothing);
    });

    testWidgets('as wide as the room that it has', (tester) async {
      final google = FakeGoogleSignInService();
      await tester.pumpWidget(_page(_web(google), width: 200));
      await tester.pump();

      expect(tester.getSize(_button).width, 200);
    });

    testWidgets('the same button at every rebuild of the page (Google draws it '
        'slowly)', (tester) async {
      final google = FakeGoogleSignInService();
      await tester.pumpWidget(_page(_web(google)));
      await tester.pump();
      final before = tester.widget(_button);

      // The page is built again (the Register page does it at every key).
      await tester.pumpWidget(_page(_web(google)));
      await tester.pump();

      expect(identical(tester.widget(_button), before), isTrue);
    });

    // Bonus VI.1: Google draws its button at most 400 wide.
    testWidgets('a room wider than 400 (a wide window): the button stays 400 '
        'wide, in the middle, still 48 high', (tester) async {
      final google = FakeGoogleSignInService();
      await tester.pumpWidget(_page(_web(google), width: 700));
      await tester.pump();

      final button = tester.getRect(_button);
      expect(button.width, 400);
      expect(button.center.dx, 350);
      expect(tester.getSize(find.byType(GoogleWebButton)), const Size(700, 48));
    });

    testWidgets('a wider room after 400 does not draw the button again (no new '
        'button at every pixel while a window is resized)', (tester) async {
      final google = FakeGoogleSignInService();
      await tester.pumpWidget(_page(_web(google), width: 640));
      await tester.pump();
      final before = tester.widget(_button);

      await tester.pumpWidget(_page(_web(google), width: 900));
      await tester.pump();

      expect(identical(tester.widget(_button), before), isTrue);
    });

    testWidgets('a new button when the room changes', (tester) async {
      final google = FakeGoogleSignInService();
      await tester.pumpWidget(_page(_web(google), width: 169));
      await tester.pump();
      final before = tester.widget(_button);

      await tester.pumpWidget(_page(_web(google), width: 300));
      await tester.pump();

      expect(identical(tester.widget(_button), before), isFalse);
      expect(tester.getSize(_button).width, 300);
    });
  });

  group('the tokens', () {
    testWidgets('every ID token of the button goes to onToken', (tester) async {
      final google = FakeGoogleSignInService();
      final tokens = <String>[];
      await tester.pumpWidget(_page(_web(google, onToken: tokens.add)));
      await tester.pump();

      google.giveToken('id-token-a');
      google.giveToken('id-token-b');
      await tester.pump();

      expect(tokens, ['id-token-a', 'id-token-b']);
    });

    testWidgets('the token goes even before Google is ready', (tester) async {
      final google = FakeGoogleSignInService(ready: Completer<void>().future);
      final tokens = <String>[];
      await tester.pumpWidget(_page(_web(google, onToken: tokens.add)));

      google.giveToken('id-token-a');
      await tester.pump();

      expect(tokens, ['id-token-a']);
    });

    testWidgets('after a rebuild the last onToken is the one that is called', (
      tester,
    ) async {
      final google = FakeGoogleSignInService();
      final first = <String>[];
      final second = <String>[];
      await tester.pumpWidget(_page(_web(google, onToken: first.add)));
      await tester.pumpWidget(_page(_web(google, onToken: second.add)));

      google.giveToken('id-token-a');
      await tester.pump();

      expect(first, isEmpty);
      expect(second, ['id-token-a']);
    });

    testWidgets('a button that is gone stops listening', (tester) async {
      final google = FakeGoogleSignInService();
      final tokens = <String>[];
      await tester.pumpWidget(_page(_web(google, onToken: tokens.add)));
      expect(google.hasListener, isTrue);

      await tester.pumpWidget(const MaterialApp(home: SizedBox()));

      expect(google.hasListener, isFalse);
      google.giveToken('id-token-a');
      await tester.pump();
      expect(tokens, isEmpty);
    });

    testWidgets('another stream of tokens: it listens to the new one only', (
      tester,
    ) async {
      final old = FakeGoogleSignInService();
      final fresh = FakeGoogleSignInService();
      final tokens = <String>[];
      await tester.pumpWidget(_page(_web(old, onToken: tokens.add)));
      await tester.pumpWidget(_page(_web(fresh, onToken: tokens.add)));

      old.giveToken('from-the-old-one');
      fresh.giveToken('from-the-new-one');
      await tester.pump();

      expect(tokens, ['from-the-new-one']);
      expect(old.hasListener, isFalse);
    });

    testWidgets('a problem on the stream is not for the user: no crash', (
      tester,
    ) async {
      final controller = StreamController<String>.broadcast();
      addTearDown(controller.close);
      final tokens = <String>[];
      final web = GoogleWebSignIn(
        ready: Future<void>.value(),
        tokens: controller.stream,
        onToken: tokens.add,
      );
      await tester.pumpWidget(_page(web));

      controller.addError(StateError('Google said no'));
      controller.add('id-token-after');
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(tokens, ['id-token-after']);
    });
  });
}
