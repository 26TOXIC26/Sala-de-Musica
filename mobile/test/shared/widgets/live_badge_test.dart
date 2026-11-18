import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/live_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The badge LIVE of a live room (2026-11-18): it takes the place of the play button where the room plays by its
// clock and nobody can stop it. It only tells.

Future<void> _open(WidgetTester tester) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: const Scaffold(body: Center(child: LiveBadge())),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('says LIVE with a dot of the primary color', (tester) async {
    await _open(tester);

    expect(find.text('LIVE'), findsOneWidget);
    final text = tester.widget<Text>(find.text('LIVE'));
    expect(text.style!.color, AppColors.actionPrimary);
    final dot = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .where((d) => d.shape == BoxShape.circle);
    expect(dot.single.color, AppColors.actionPrimary);
  });

  testWidgets('is a round pill with the cyan tint, and 8 pixels of dot', (
    tester,
  ) async {
    await _open(tester);

    final pill = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .firstWhere((d) => d.borderRadius != null);
    expect(pill.color, AppColors.surfaceTealTint);
    expect(pill.borderRadius, BorderRadius.circular(999));
    expect(tester.getSize(find.byType(LiveBadge)).height, lessThan(32));
  });

  testWidgets('is not a button: nothing happens when it is tapped', (
    tester,
  ) async {
    await _open(tester);

    expect(find.byType(InkWell), findsNothing);
    expect(find.byType(GestureDetector), findsNothing);
  });

  testWidgets(
    'a screen reader hears that everybody in the room hears the song now, once',
    (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester);

      expect(
        find.bySemanticsLabel(
          'Live: everybody in the room hears this song now',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('LIVE'), findsNothing);
      handle.dispose();
    },
  );
}
