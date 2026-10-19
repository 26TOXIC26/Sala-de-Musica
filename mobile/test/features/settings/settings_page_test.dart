import 'package:app/app/router/app_routes.dart';
import 'package:app/core/config/server_address.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

/// The text that is in the address field now.
String _fieldText(WidgetTester tester) {
  return tester.widget<TextField>(find.byType(TextField)).controller!.text;
}

/// Types [text] in the address field and taps the Save button.
Future<void> _typeAndSave(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.text('Save'));
  await tester.pumpAndSettle();
}

void main() {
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

        final box = tester.getRect(find.byType(TextField));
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
}
