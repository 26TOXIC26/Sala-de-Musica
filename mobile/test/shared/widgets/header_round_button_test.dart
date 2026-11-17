import 'package:app/app/theme/app_colors.dart';
import 'package:app/shared/widgets/header_round_button.dart';
import 'package:app/shared/widgets/pressable_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The round button of the top of a page: 36, the chip color, a thin line, a soft answer.

Widget _app({VoidCallback? onTap}) => MaterialApp(
  home: Scaffold(
    body: Align(
      alignment: Alignment.topLeft,
      child: HeaderRoundButton(
        onTap: onTap ?? () {},
        child: const Text('x', key: Key('icon')),
      ),
    ),
  ),
);

void main() {
  testWidgets('is a round button of 36 with its child in the middle', (
    tester,
  ) async {
    await tester.pumpWidget(_app());

    expect(tester.getSize(find.byType(HeaderRoundButton)), const Size(36, 36));
    expect(
      tester.getCenter(find.byKey(const Key('icon'))),
      tester.getCenter(find.byType(HeaderRoundButton)),
    );
    final surface = tester.widget<PressableSurface>(
      find.byType(PressableSurface),
    );
    expect(surface.shape, BoxShape.circle);
    expect(surface.color, AppColors.surfaceChip);
    expect(surface.borderColor, AppColors.borderSubtle);
    expect(surface.hoverColor, AppColors.surfaceCard);
    expect(
      surface.hoverBorderColor,
      AppColors.actionPrimary.withValues(alpha: 0.4),
    );
  });

  testWidgets('a tap calls onTap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_app(onTap: () => taps++));

    await tester.tap(find.byType(HeaderRoundButton));

    expect(taps, 1);
  });
}
