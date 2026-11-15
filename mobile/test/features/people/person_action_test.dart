import 'dart:async';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/data/friends_data.dart';
import 'package:app/features/people/person_action.dart';
import 'package:app/shared/widgets/app_button.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The button or the pill under the name on the page of another user (mini phase
// 2.16): one look for each way that the user can stand with the person.

Future<void> _open(
  WidgetTester tester,
  Relation relation, {
  Future<void> Function()? onAdd,
  Future<void> Function()? onAccept,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PersonAction(
                relation: relation,
                onAdd: onAdd ?? () async {},
                onAccept: onAccept ?? () async {},
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('no relation: the big button "Add friend" with the icon of a '
      'person and a plus, 318 x 52', (tester) async {
    await _open(tester, Relation.none);

    final button = tester.widget<PrimaryButton>(find.byType(PrimaryButton));
    expect(button.label, 'Add friend');
    expect(button.iconAsset, 'assets/icons/user_round_plus.svg');
    expect(button.size, AppButtonSize.large);
    expect(
      tester.getRect(find.byType(PrimaryButton)),
      const Rect.fromLTWH(36, 36, 318, 52),
    );
  });

  testWidgets('a tap on "Add friend" calls onAdd, once', (tester) async {
    var added = 0;
    await _open(tester, Relation.none, onAdd: () async => added++);

    await tester.tap(find.text('Add friend'));
    await tester.pump();

    expect(added, 1);
  });

  testWidgets('"Request sent": the pill with a clock, in the chip color', (
    tester,
  ) async {
    await _open(tester, Relation.requested);

    expect(find.byType(PrimaryButton), findsNothing);
    final pill = tester.widget<StatusPill>(find.byType(StatusPill));
    expect(pill.text, 'Request sent');
    expect(pill.background, AppColors.surfaceChip);
    expect(pill.color, AppColors.textSoft);
    expect(
      (pill.leading! as StatusPillIcon).asset,
      'assets/icons/clock_3_12.svg',
    );
  });

  testWidgets('"Request declined": the pill with an x in the error colors, '
      'no button', (tester) async {
    await _open(tester, Relation.declined);

    expect(find.byType(PrimaryButton), findsNothing);
    expect(find.text('Request sent'), findsNothing);
    final pill = tester.widget<StatusPill>(find.byType(StatusPill));
    expect(pill.text, 'Request declined');
    expect(pill.background, AppColors.surfaceError);
    expect(pill.color, AppColors.textError);
    expect((pill.leading! as StatusPillIcon).asset, 'assets/icons/x.svg');
  });

  testWidgets('friends: the green pill "Friends"', (tester) async {
    await _open(tester, Relation.friends);

    expect(find.byType(PrimaryButton), findsNothing);
    final pill = tester.widget<StatusPill>(find.byType(StatusPill));
    expect(pill.text, 'Friends');
    expect(pill.background, AppColors.surfaceSuccessTint);
  });

  testWidgets('the person asked the user: the big button "Accept" with no '
      'icon, and a tap calls onAccept (not onAdd)', (tester) async {
    var added = 0;
    var accepted = 0;
    await _open(
      tester,
      Relation.asked,
      onAdd: () async => added++,
      onAccept: () async => accepted++,
    );

    final button = tester.widget<PrimaryButton>(find.byType(PrimaryButton));
    expect(button.label, 'Accept');
    expect(button.iconAsset, isNull);

    await tester.tap(find.text('Accept'));
    await tester.pump();

    expect(accepted, 1);
    expect(added, 0);
  });

  testWidgets('while the call runs the button shows its spinner and a second '
      'tap sends nothing', (tester) async {
    final answer = Completer<void>();
    var added = 0;
    await _open(
      tester,
      Relation.none,
      onAdd: () {
        added++;
        return answer.future;
      },
    );

    await tester.tap(find.text('Add friend'));
    await tester.pump();
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).isLoading,
      isTrue,
    );
    // The same button called again (two taps before the redraw) sends nothing.
    final press = tester
        .widget<PrimaryButton>(find.byType(PrimaryButton))
        .onPressed!;
    press();
    await tester.pump();
    expect(added, 1);

    answer.complete();
    await tester.pumpAndSettle();
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).isLoading,
      isFalse,
    );
  });

  testWidgets('a problem: a snack bar with the sentence of the app, and the '
      'button is back', (tester) async {
    await _open(
      tester,
      Relation.none,
      onAdd: () async => throw const ApiException(
        kind: ApiErrorKind.server,
        message: 'The server had a problem. Try again later.',
      ),
    );

    await tester.tap(find.text('Add friend'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.text('The server had a problem. Try again later.'),
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).isLoading,
      isFalse,
    );
  });

  testWidgets('an answer that comes after the page is closed: no error', (
    tester,
  ) async {
    final answer = Completer<void>();
    await _open(tester, Relation.none, onAdd: () => answer.future);
    await tester.tap(find.text('Add friend'));
    await tester.pump();

    await tester.pumpWidget(const SizedBox());
    answer.completeError(Exception('late'));
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
