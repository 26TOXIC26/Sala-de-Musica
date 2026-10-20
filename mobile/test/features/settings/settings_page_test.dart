import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/core/config/server_address.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http_adapter.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

/// The text that is in the address field now.
String _fieldText(WidgetTester tester) {
  return tester.widget<TextField>(find.byType(TextField)).controller!.text;
}

/// Lets a few frames pass while a test is still waiting for its answer.
///
/// `pumpAndSettle` cannot be used then: the spinner of "Testing…" never stops.
Future<void> _letItRun(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Types [text] in the address field and taps the Save button.
Future<void> _typeAndSave(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.text('Save'));
  await tester.pumpAndSettle();
}

void main() {
  // The pills need the real width of the text (see `loadAppFonts`).
  setUpAll(loadAppFonts);

  testWidgets('shows the Server card of the design', (tester) async {
    await pumpApp(tester, location: AppRoutes.settings);

    expect(find.text('Settings'), findsOneWidget); // the title of the page
    expect(find.text('Server'), findsOneWidget); // the title of the card
    expect(find.text('Server address'), findsOneWidget); // the label
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Use default'), findsOneWidget);
    expect(find.text('Only change this for testing.'), findsOneWidget);
  });

  testWidgets('the field has the size of the Figma field, on a phone and on a '
      'computer', (tester) async {
    // On a computer (and in Chrome) Flutter makes fields smaller by default.
    // The field must stay the same, so we test both kinds of system.
    for (final platform in [TargetPlatform.android, TargetPlatform.linux]) {
      debugDefaultTargetPlatformOverride = platform;
      try {
        await pumpApp(tester, location: AppRoutes.settings);

        // The box of the field: the dark rounded box around the text.
        final box = tester.getRect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).color ==
                    AppColors.surfaceTextField,
          ),
        );
        final text = tester.getRect(find.byType(EditableText));

        // Figma: the box is 48 pixels high, the text starts 16 pixels from the
        // left edge and ends 14 pixels from the right edge.
        expect(box.height, 48, reason: '$platform: height');
        expect(text.left - box.left, 16, reason: '$platform: left');
        expect(box.right - text.right, 14, reason: '$platform: right');
        expect(text.top - box.top, 13, reason: '$platform: top');
      } finally {
        // Flutter wants this back to `null` before the test ends.
        debugDefaultTargetPlatformOverride = null;
      }
    }
  });

  testWidgets('the field starts with the default address', (tester) async {
    await pumpApp(tester, location: AppRoutes.settings);

    expect(_fieldText(tester), defaultServerAddressForThisDevice());
  });

  testWidgets('the field starts with the saved address', (tester) async {
    final preferences = await fakePreferences({
      serverAddressKey: 'http://192.168.1.20:8000',
    });
    await pumpApp(
      tester,
      location: AppRoutes.settings,
      preferences: preferences,
    );

    expect(_fieldText(tester), 'http://192.168.1.20:8000');
  });

  testWidgets('Save keeps a good address on the device (cleaned)', (
    tester,
  ) async {
    final preferences = await fakePreferences();
    await pumpApp(
      tester,
      location: AppRoutes.settings,
      preferences: preferences,
    );

    await _typeAndSave(tester, '  http://192.168.1.20:8000/  ');

    // Saved without the spaces and without the / at the end...
    expect(preferences.getString(serverAddressKey), 'http://192.168.1.20:8000');
    // ...and the field shows the clean address, with a good news under it.
    expect(_fieldText(tester), 'http://192.168.1.20:8000');
    expect(find.text('Saved.'), findsOneWidget);
  });

  testWidgets('Save also works with the Done key of the keyboard', (
    tester,
  ) async {
    final preferences = await fakePreferences();
    await pumpApp(
      tester,
      location: AppRoutes.settings,
      preferences: preferences,
    );

    await tester.enterText(find.byType(TextField), 'http://10.0.2.2:8000');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(preferences.getString(serverAddressKey), 'http://10.0.2.2:8000');
    expect(find.text('Saved.'), findsOneWidget);
  });

  testWidgets(
    'a text that is not an address shows an error and saves nothing',
    (tester) async {
      final preferences = await fakePreferences();
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        preferences: preferences,
      );

      await _typeAndSave(tester, 'localhost:8000');

      expect(
        find.text('The address must start with http:// or https://'),
        findsOneWidget,
      );
      expect(find.text('Saved.'), findsNothing);
      expect(preferences.containsKey(serverAddressKey), isFalse);
    },
  );

  testWidgets('typing again removes the old message', (tester) async {
    await pumpApp(tester, location: AppRoutes.settings);
    await _typeAndSave(tester, 'nonsense');
    expect(
      find.text('The address must start with http:// or https://'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), 'http://localhost:8000');
    await tester.pump();

    expect(
      find.text('The address must start with http:// or https://'),
      findsNothing,
    );
  });

  testWidgets('Use default forgets the saved address', (tester) async {
    final preferences = await fakePreferences({
      serverAddressKey: 'http://192.168.1.20:8000',
    });
    await pumpApp(
      tester,
      location: AppRoutes.settings,
      preferences: preferences,
    );

    await tester.tap(find.text('Use default'));
    await tester.pumpAndSettle();

    expect(preferences.containsKey(serverAddressKey), isFalse);
    expect(_fieldText(tester), defaultServerAddressForThisDevice());
    expect(find.text('Back to the default address.'), findsOneWidget);
  });

  testWidgets(
    'after the app is closed and opened again, the address is still there',
    (tester) async {
      final preferences = await fakePreferences();
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        preferences: preferences,
      );
      await _typeAndSave(tester, 'http://192.168.1.20:8000');

      // Close the app completely (an empty screen), then open it again with the
      // same saved settings.
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        preferences: preferences,
      );

      expect(_fieldText(tester), 'http://192.168.1.20:8000');
    },
  );

  group('Test connection', () {
    testWidgets('is in the card, and shows no result at first', (tester) async {
      await pumpApp(tester, location: AppRoutes.settings);

      expect(find.text('Test connection'), findsOneWidget);
      expect(find.text('Connected'), findsNothing);
      expect(find.text("Can't reach the server"), findsNothing);
      expect(find.text('Testing…'), findsNothing);
    });

    testWidgets('is under the field and above the Save buttons, like Figma', (
      tester,
    ) async {
      await pumpApp(tester, location: AppRoutes.settings);

      final field = tester.getCenter(find.byType(TextField)).dy;
      final test = tester.getCenter(find.text('Test connection')).dy;
      final save = tester.getCenter(find.text('Save')).dy;
      expect(test, greaterThan(field));
      expect(save, greaterThan(test));
    });

    testWidgets('says Connected when the backend answers, even with a 401', (
      tester,
    ) async {
      // 401 = "who are you?". The server is there, so the app is connected.
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        adapter: FakeHttpAdapter.answers(401),
      );

      await tester.tap(find.text('Test connection'));
      await tester.pumpAndSettle();

      expect(find.text('Connected'), findsOneWidget);
      expect(find.text("Can't reach the server"), findsNothing);
    });

    testWidgets("says Can't reach the server when nothing answers", (
      tester,
    ) async {
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        adapter: FakeHttpAdapter.down(),
      );

      await tester.tap(find.text('Test connection'));
      await tester.pumpAndSettle();

      expect(find.text("Can't reach the server"), findsOneWidget);
      expect(find.text('Connected'), findsNothing);
    });

    testWidgets('tests the address of the field, with the 3 headers', (
      tester,
    ) async {
      final adapter = FakeHttpAdapter.answers(401);
      final preferences = await fakePreferences();
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        preferences: preferences,
        adapter: adapter,
      );

      await tester.enterText(
        find.byType(TextField),
        '  http://192.168.1.20:8000/  ',
      );
      await tester.tap(find.text('Test connection'));
      await tester.pumpAndSettle();

      // The typed address was tested (cleaned), and it was not saved.
      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.toString(), 'http://192.168.1.20:8000/api/auth/me/');
      expect(request.headers['X-Client-Platform'], 'Android');
      expect(request.headers['X-Device-Model'], 'Pixel 8');
      expect(request.headers['X-App-Version'], '0.1.0');
      expect(preferences.containsKey(serverAddressKey), isFalse);
    });

    testWidgets('does not test an address that is not valid', (tester) async {
      final adapter = FakeHttpAdapter.answers(200);
      await pumpApp(tester, location: AppRoutes.settings, adapter: adapter);

      await tester.enterText(find.byType(TextField), 'localhost:8000');
      await tester.tap(find.text('Test connection'));
      await tester.pumpAndSettle();

      // The same problem as for Save, and nothing was sent.
      expect(
        find.text('The address must start with http:// or https://'),
        findsOneWidget,
      );
      expect(adapter.requests, isEmpty);
      expect(find.text('Connected'), findsNothing);
    });

    testWidgets('shows Testing… and turns the button off while it waits', (
      tester,
    ) async {
      final answer = Completer<ResponseBody>();
      final adapter = FakeHttpAdapter((options) => answer.future);
      await pumpApp(tester, location: AppRoutes.settings, adapter: adapter);

      await tester.tap(find.text('Test connection'));
      await _letItRun(tester);

      expect(find.text('Testing…'), findsOneWidget);
      // A second tap does nothing: only one question was sent.
      await tester.tap(find.text('Test connection'));
      await _letItRun(tester);
      expect(adapter.requests.length, 1);

      answer.complete(ResponseBody.fromString('{}', 401));
      await tester.pumpAndSettle();

      expect(find.text('Testing…'), findsNothing);
      expect(find.text('Connected'), findsOneWidget);
    });

    testWidgets('typing removes the result, and an old answer is ignored', (
      tester,
    ) async {
      final answer = Completer<ResponseBody>();
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        adapter: FakeHttpAdapter((options) => answer.future),
      );

      await tester.tap(find.text('Test connection'));
      await _letItRun(tester);
      expect(find.text('Testing…'), findsOneWidget);

      // The user changes the address while the test waits. (It must be another
      // address than the one in the field, or Flutter sends no "changed" event.)
      await tester.enterText(
        find.byType(TextField),
        'http://192.168.1.20:8000',
      );
      await tester.pump();
      expect(find.text('Testing…'), findsNothing);

      // The old answer comes late. It is about the old address, so it is ignored.
      answer.complete(ResponseBody.fromString('{}', 200));
      await tester.pumpAndSettle();
      expect(find.text('Connected'), findsNothing);
    });

    testWidgets('typing also removes an old Connected', (tester) async {
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        adapter: FakeHttpAdapter.answers(200),
      );
      await tester.tap(find.text('Test connection'));
      await tester.pumpAndSettle();
      expect(find.text('Connected'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        'http://192.168.1.20:8000',
      );
      await tester.pump();

      expect(find.text('Connected'), findsNothing);
    });

    testWidgets('Use default also removes the old result', (tester) async {
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        adapter: FakeHttpAdapter.answers(200),
      );
      await tester.tap(find.text('Test connection'));
      await tester.pumpAndSettle();
      expect(find.text('Connected'), findsOneWidget);

      await tester.tap(find.text('Use default'));
      await tester.pumpAndSettle();

      expect(find.text('Connected'), findsNothing);
    });
  });
}
