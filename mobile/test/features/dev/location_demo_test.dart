import 'dart:async';

import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/location/distance.dart';
import 'package:app/core/location/location_service.dart';
import 'package:app/features/dev/location_demo.dart';
import 'package:app/features/dev/style_guide_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/secondary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The button *My position* of the style guide (mini phase 4.3).

class _FakeService implements LocationService {
  _FakeService(this.answer);

  /// A `GeoPoint`, or a `LocationException`; a test can also give a `Completer`.
  Object answer;
  int calls = 0;

  @override
  Future<GeoPoint> currentPosition() async {
    calls++;
    final value = answer;
    if (value is Completer<GeoPoint>) return value.future;
    if (value is LocationException) throw value;
    return value as GeoPoint;
  }
}

Future<void> _open(WidgetTester tester, LocationService service) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: LocationDemo(service: service),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('at the start: only the button, nothing is read', (tester) async {
    final service = _FakeService(const GeoPoint(48.8566, 2.3522));
    await _open(tester, service);

    expect(find.text('My position'), findsOneWidget);
    expect(find.textContaining('Latitude'), findsNothing);
    expect(find.byType(AppBanner), findsNothing);
    expect(service.calls, 0);
  });

  testWidgets('a tap shows the position and the distance to the Eiffel Tower', (
    tester,
  ) async {
    final service = _FakeService(const GeoPoint(48.8566, 2.3522));
    await _open(tester, service);

    await tester.tap(find.text('My position'));
    await tester.pump();
    await tester.pump();

    expect(service.calls, 1);
    expect(find.text('Latitude 48.85660, longitude 2.35220'), findsOneWidget);
    // Paris centre to the Eiffel Tower: about 4.4 km.
    final meters = const GeoPoint(48.8566, 2.3522).distanceTo(eiffelTower);
    expect(meters, inInclusiveRange(4000, 5000));
    expect(find.text('Eiffel Tower: 4.2 km'), findsOneWidget);
  });

  testWidgets('right at the Eiffel Tower it says 0 m', (tester) async {
    await _open(tester, _FakeService(eiffelTower));

    await tester.tap(find.text('My position'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Eiffel Tower: 0 m'), findsOneWidget);
  });

  testWidgets(
    'while it waits the button is a spinner and a second tap does nothing',
    (tester) async {
      final gate = Completer<GeoPoint>();
      final service = _FakeService(gate);
      await _open(tester, service);

      await tester.tap(find.text('My position'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(SecondaryButton).first, warnIfMissed: false);
      await tester.pump();
      expect(service.calls, 1);

      gate.complete(const GeoPoint(1, 2));
      await tester.pump();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.textContaining('Latitude 1.00000'), findsOneWidget);
    },
  );

  for (final problem in LocationProblem.values) {
    testWidgets('$problem: the sentence in a red banner, no position', (
      tester,
    ) async {
      await _open(tester, _FakeService(LocationException(problem)));

      await tester.tap(find.text('My position'));
      await tester.pump();
      await tester.pump();

      expect(find.text(LocationException(problem).message), findsOneWidget);
      expect(
        tester.widget<AppBanner>(find.byType(AppBanner)).kind,
        AppBannerKind.error,
      );
      expect(find.textContaining('Latitude'), findsNothing);
    });
  }

  testWidgets(
    'a new try after a problem clears the banner and shows the position',
    (tester) async {
      final service = _FakeService(
        const LocationException(LocationProblem.denied),
      );
      await _open(tester, service);
      await tester.tap(find.text('My position'));
      await tester.pump();
      await tester.pump();
      expect(find.byType(AppBanner), findsOneWidget);

      service.answer = const GeoPoint(48.8566, 2.3522);
      await tester.tap(find.text('My position'));
      await tester.pump();
      await tester.pump();

      expect(find.byType(AppBanner), findsNothing);
      expect(find.textContaining('Latitude 48.85660'), findsOneWidget);
    },
  );

  testWidgets(
    'a new try after a position replaces it, and a problem removes it',
    (tester) async {
      final service = _FakeService(const GeoPoint(1, 2));
      await _open(tester, service);
      await tester.tap(find.text('My position'));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('Latitude 1.00000'), findsOneWidget);

      service.answer = const LocationException(LocationProblem.servicesOff);
      await tester.tap(find.text('My position'));
      await tester.pump();
      await tester.pump();

      expect(find.textContaining('Latitude'), findsNothing);
      expect(
        find.text('Location is turned off. Turn it on and try again.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('the style guide has the section Location with the button', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const StyleGuidePage()),
    );

    expect(find.text('Location'), findsOneWidget);
    expect(find.byType(LocationDemo), findsOneWidget);
    expect(find.text('My position'), findsOneWidget);
  });
}
