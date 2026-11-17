import 'package:app/app/theme/app_colors.dart';
import 'package:app/shared/widgets/app_image.dart';
import 'package:app/shared/widgets/logo_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The logo of Sala de Musica in a tile: the splash page, the Welcome page and the side bar.

Widget _app(Widget child) => MaterialApp(
  home: Scaffold(
    body: Align(alignment: Alignment.topLeft, child: child),
  ),
);

void main() {
  testWidgets('is a square of the size that it is given, with the line over '
      'the picture (no room taken)', (tester) async {
    await tester.pumpWidget(_app(const LogoMark(size: 40, radius: 12)));

    expect(tester.getSize(find.byType(LogoMark)), const Size(40, 40));
    expect(tester.getSize(find.byType(AppImage)), const Size(40, 40));
    final line = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(LogoMark),
        matching: find.byType(DecoratedBox),
      ),
    );
    expect(line.position, DecorationPosition.foreground);
    final look = line.decoration as BoxDecoration;
    expect(look.border, Border.all(color: AppColors.borderSubtle));
    expect(look.borderRadius, BorderRadius.circular(12));
  });

  testWidgets('cuts the picture in the corners that it is given', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const LogoMark(size: 64, radius: 18)));

    final clip = tester.widget<ClipRRect>(
      find.descendant(
        of: find.byType(LogoMark),
        matching: find.byType(ClipRRect),
      ),
    );
    expect(clip.borderRadius, BorderRadius.circular(18));
    expect(tester.getSize(find.byType(LogoMark)), const Size(64, 64));
  });

  testWidgets('draws the mark of the logo, decoded at 3 times its size', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const LogoMark(size: 40, radius: 12)));

    expect(
      tester.widget<AppImage>(find.byType(AppImage)).image,
      const ResizeImage(AssetImage('assets/images/logo_mark.png'), width: 120),
    );
    expect(tester.widget<AppImage>(find.byType(AppImage)).fit, BoxFit.cover);
  });
}
