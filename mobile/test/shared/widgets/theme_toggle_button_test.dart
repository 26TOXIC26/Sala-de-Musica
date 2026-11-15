import 'package:app/data/theme_controller.dart';
import 'package:app/shared/widgets/theme_toggle_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ThemeToggleButton displays and toggles theme mode', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: ThemeToggleButton(),
          ),
        ),
      ),
    );

    expect(find.byType(ThemeToggleButton), findsOneWidget);
    expect(container.read(themeControllerProvider), ThemeMode.dark);

    // Tap to switch to light mode
    await tester.tap(find.byType(ThemeToggleButton));
    await tester.pumpAndSettle();

    expect(container.read(themeControllerProvider), ThemeMode.light);

    // Tap again to switch back to dark mode
    await tester.tap(find.byType(ThemeToggleButton));
    await tester.pumpAndSettle();

    expect(container.read(themeControllerProvider), ThemeMode.dark);
  });
}
