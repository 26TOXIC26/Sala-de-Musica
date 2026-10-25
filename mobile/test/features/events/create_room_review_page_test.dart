import 'package:app/app/router/app_routes.dart';
import 'package:app/features/events/create_room_page.dart';
import 'package:app/features/events/create_room_review_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// Step 2 of Create Room is only a placeholder until mini phase 4.11 draws it.

void main() {
  setUpAll(loadAppFonts);

  Future<void> open(WidgetTester tester) async {
    final backend = FakeAuthBackend()
      ..validAccess = fakeLogin.accessToken
      ..validRefresh = fakeLogin.refreshToken;
    await pumpApp(
      tester,
      location: AppRoutes.createRoomReview,
      adapter: backend.adapter,
    );
  }

  testWidgets('the address /events/create/review opens the placeholder', (
    tester,
  ) async {
    await open(tester);

    expect(find.byType(CreateRoomReviewPage), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);
    expect(
      find.text('The review of your room comes in the next step.'),
      findsOneWidget,
    );
  });

  testWidgets('it has an Edit button that goes back to the form', (
    tester,
  ) async {
    await open(tester);

    expect(find.widgetWithText(ElevatedButton, 'Edit'), findsNothing);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(find.byType(CreateRoomPage), findsOneWidget);
    expect(find.byType(CreateRoomReviewPage), findsNothing);
  });
}
