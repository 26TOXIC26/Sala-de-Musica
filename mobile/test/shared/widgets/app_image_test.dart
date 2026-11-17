import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

// Light mode is the dark look seen through one color filter that covers the app (like
// `MusicRoomApp` does). A picture goes through AppImage, which turns its colors back; a
// bare Image would show them turned (a blue sky orange, a dark photo bright).

const _cover = AssetImage('assets/images/editor_cover.jpg');
const _logo = AssetImage('assets/images/event_cover_live.jpg');

/// The app as `MusicRoomApp` builds it: the light theme, and in light mode the filter
/// over everything.
Widget _app(ThemeMode mode, Widget child) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: mode,
    themeAnimationDuration: Duration.zero,
    builder: (context, page) {
      if (mode != ThemeMode.light) return page!;
      return ColorFiltered(
        colorFilter: const ColorFilter.matrix(AppTheme.lightColorFilterMatrix),
        child: page,
      );
    },
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 100, height: 100, child: child),
      ),
    ),
  );
}

/// Draws [child] in [mode] and gives the average color (red, green, blue) of the
/// middle of the picture, as the screen shows it.
Future<List<double>> _middleColor(
  WidgetTester tester,
  ThemeMode mode,
  Widget child,
  ImageProvider provider,
) async {
  tester.view.physicalSize = const Size(200, 200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(mode, child));
  await tester.runAsync(
    () => precacheImage(provider, tester.element(find.byType(Scaffold))),
  );
  await tester.pump();

  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  final bytes = await tester.runAsync(() async {
    final image = await layer.toImage(const Rect.fromLTWH(0, 0, 200, 200));
    return (await image.toByteData())!;
  });
  return _average(bytes!, 200, const Rect.fromLTWH(40, 40, 20, 20));
}

List<double> _average(ByteData bytes, int width, Rect area) {
  final sum = [0.0, 0.0, 0.0];
  var count = 0;
  for (var y = area.top.toInt(); y < area.bottom; y++) {
    for (var x = area.left.toInt(); x < area.right; x++) {
      final i = (y * width + x) * 4;
      for (var channel = 0; channel < 3; channel++) {
        sum[channel] += bytes.getUint8(i + channel);
      }
      count++;
    }
  }
  return [for (final value in sum) value / count];
}

double _gap(List<double> a, List<double> b) {
  var worst = 0.0;
  for (var i = 0; i < 3; i++) {
    final gap = (a[i] - b[i]).abs();
    if (gap > worst) worst = gap;
  }
  return worst;
}

Finder get _filters => find.descendant(
  of: find.byType(AppImage),
  matching: find.byType(ColorFiltered),
);

/// A picture that cannot be loaded.
class _Broken extends ImageProvider<_Broken> {
  const _Broken();

  @override
  Future<_Broken> obtainKey(ImageConfiguration configuration) =>
      Future.value(this);

  @override
  ImageStreamCompleter loadImage(_Broken key, ImageDecoderCallback decode) {
    return OneFrameImageStreamCompleter(
      Future<ImageInfo>.error(Exception('no picture')),
    );
  }
}

void main() {
  group('the colors of the picture', () {
    testWidgets('in dark mode nothing touches the picture', (tester) async {
      await tester.pumpWidget(
        _app(ThemeMode.dark, const AppImage(image: _cover, fit: BoxFit.cover)),
      );

      expect(_filters, findsNothing);
    });

    testWidgets(
      'in light mode the picture gets the inverse of the filter of the '
      'app',
      (tester) async {
        await tester.pumpWidget(
          _app(
            ThemeMode.light,
            const AppImage(image: _cover, fit: BoxFit.cover),
          ),
        );

        final filter = tester.widget<ColorFiltered>(_filters);
        expect(
          filter.colorFilter,
          const ColorFilter.matrix(AppTheme.lightColorFilterInverseMatrix),
        );
      },
    );

    for (final provider in [_cover, _logo]) {
      testWidgets('light mode shows the same colors as dark mode '
          '(${provider.assetName})', (tester) async {
        const picture = AppImage(image: _cover, fit: BoxFit.cover);
        final dark = await _middleColor(
          tester,
          ThemeMode.dark,
          AppImage(image: provider, fit: BoxFit.cover),
          provider,
        );
        final light = await _middleColor(
          tester,
          ThemeMode.light,
          AppImage(image: provider, fit: BoxFit.cover),
          provider,
        );

        expect(picture.image, _cover);
        expect(_gap(dark, light), lessThan(8), reason: '$dark and $light');
      });
    }

    testWidgets('a bare Image is turned by the filter: this is what AppImage '
        'prevents', (tester) async {
      final dark = await _middleColor(
        tester,
        ThemeMode.dark,
        const Image(image: _cover, fit: BoxFit.cover),
        _cover,
      );
      final light = await _middleColor(
        tester,
        ThemeMode.light,
        const Image(image: _cover, fit: BoxFit.cover),
        _cover,
      );

      expect(_gap(dark, light), greaterThan(40), reason: '$dark and $light');
    });
  });

  group('a picture that cannot be loaded', () {
    testWidgets('shows what errorBuilder gives, which follows the page: it is '
        'not turned back', (tester) async {
      await tester.pumpWidget(
        _app(
          ThemeMode.light,
          AppImage(
            image: const _Broken(),
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                const ColoredBox(key: Key('note'), color: Colors.red),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('note')), findsOneWidget);
      // No filter between the picture and the note, so only the filter of the app turns it.
      expect(
        find.descendant(
          of: find.byType(AppImage),
          matching: find.byType(ColorFiltered),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the size, the fit and the semantics go to the picture', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        ThemeMode.dark,
        const AppImage(
          image: _cover,
          width: 64,
          height: 48,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.width, 64);
    expect(image.height, 48);
    expect(image.fit, BoxFit.cover);
    expect(image.excludeFromSemantics, isTrue);
    expect(image.image, _cover);
  });
}
