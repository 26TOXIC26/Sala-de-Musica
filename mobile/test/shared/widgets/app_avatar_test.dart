import 'dart:typed_data';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/shared/widgets/premium_ring.dart';

// A picture of 1 pixel (a red dot), so that the test needs no file.
final Uint8List _onePixel = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0xF0,
  0x1F, 0x00, 0x05, 0x00, 0x01, 0xFF, 0x89, 0x99, 0x3D, 0x1D, 0x00, 0x00,
  0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

Widget _page(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(alignment: Alignment.topLeft, child: child),
    ),
  );
}

void main() {
  testWidgets('is a circle of the size that it is given', (tester) async {
    await tester.pumpWidget(_page(const AppAvatar(size: 32)));

    expect(tester.getSize(find.byType(AppAvatar)), const Size(32, 32));
    expect(find.byType(ClipOval), findsOneWidget);
    expect(
      tester.getSize(
        find.descendant(
          of: find.byType(AppAvatar),
          matching: find.byType(ClipOval),
        ),
      ),
      const Size(32, 32),
    );
  });

  testWidgets(
    'without a picture: a person on a dark disc, half of the circle',
    (tester) async {
      await tester.pumpWidget(_page(const AppAvatar(size: 88)));

      final disc = tester.widget<ColoredBox>(
        find.descendant(
          of: find.byType(AppAvatar),
          matching: find.byType(ColoredBox),
        ),
      );
      expect(disc.color, AppColors.surfaceRaised);
      final person = tester.widget<SvgPicture>(find.byType(SvgPicture));
      expect(
        person.bytesLoader.toString(),
        contains('assets/icons/user_round.svg'),
      );
      expect(person.width, 44);
      expect(person.height, 44);
      expect(
        person.colorFilter,
        const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
      );
    },
  );

  testWidgets('a picture that cannot be loaded shows the person, and no error '
      'goes out', (tester) async {
    // A picture of the network: in the tests every one of them fails.
    await tester.pumpWidget(
      _page(
        const AppAvatar(
          size: 32,
          image: NetworkImage('https://example.com/not-there.png'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(tester.takeException(), isNull);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is SvgPicture &&
            widget.bytesLoader.toString().contains('user_round.svg'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('with a picture: it fills the circle (wide pictures are cut)', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(AppAvatar(size: 32, image: MemoryImage(_onePixel))),
    );
    await tester.pump();

    final picture = tester.widget<Image>(find.byType(Image));
    expect(picture.fit, BoxFit.cover);
    // No person on top of a picture.
    expect(find.byType(SvgPicture), findsNothing);
  });

  group('avatarImage', () {
    test('is a network picture for an address', () {
      final image = avatarImage('https://example.com/me.png');

      expect(image, isA<NetworkImage>());
      expect((image! as NetworkImage).url, 'https://example.com/me.png');
    });

    test(
      'is null for no address or an empty one (the person on a dark disc)',
      () {
        expect(avatarImage(null), isNull);
        expect(avatarImage(''), isNull);
      },
    );
  });

  group('a Premium account (bonus VI.3)', () {
    DecoratedBox ringOf(WidgetTester tester) => tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(PremiumRing),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );

    testWidgets(
      'has a ring of the primary color, inside the size that it is given',
      (tester) async {
        await tester.pumpWidget(
          _page(const AppAvatar(size: 44, premium: true)),
        );

        expect(tester.getSize(find.byType(AppAvatar)), const Size(44, 44));
        expect(tester.getSize(find.byType(PremiumRing)), const Size(44, 44));
        expect(
          (ringOf(tester).decoration as BoxDecoration).color,
          AppColors.actionPrimary,
        );
        // The picture is smaller by the ring (2 on each side), and still round.
        expect(
          tester.getSize(
            find.descendant(
              of: find.byType(AppAvatar),
              matching: find.byType(ClipOval),
            ),
          ),
          const Size(40, 40),
        );
      },
    );

    testWidgets('has no halo (it would be too much in a list)', (tester) async {
      await tester.pumpWidget(_page(const AppAvatar(size: 44, premium: true)));

      expect((ringOf(tester).decoration as BoxDecoration).boxShadow, isNull);
    });

    testWidgets(
      'the ring is thinner on a small picture: 1, 1.5, then 2 pixels',
      (tester) async {
        expect(AppAvatar.premiumRingWidth(16), 1);
        expect(AppAvatar.premiumRingWidth(24), 1.5);
        expect(AppAvatar.premiumRingWidth(32), 2);
        expect(AppAvatar.premiumRingWidth(44), 2);
        for (final size in [16.0, 24.0, 32.0, 40.0, 44.0]) {
          await tester.pumpWidget(_page(AppAvatar(size: size, premium: true)));
          expect(tester.getSize(find.byType(AppAvatar)), Size(size, size));
          final ring = AppAvatar.premiumRingWidth(size);
          expect(
            tester.getSize(
              find.descendant(
                of: find.byType(AppAvatar),
                matching: find.byType(ClipOval),
              ),
            ),
            Size(size - 2 * ring, size - 2 * ring),
            reason: 'size $size',
          );
        }
      },
    );

    testWidgets(
      'a Free account has no ring and keeps its picture as big as the size',
      (tester) async {
        await tester.pumpWidget(_page(const AppAvatar(size: 44)));

        expect(find.byType(PremiumRing), findsNothing);
        expect(
          tester.getSize(
            find.descendant(
              of: find.byType(AppAvatar),
              matching: find.byType(ClipOval),
            ),
          ),
          const Size(44, 44),
        );
      },
    );

    testWidgets(
      'a Premium account without a picture keeps the person on a dark disc',
      (tester) async {
        await tester.pumpWidget(
          _page(const AppAvatar(size: 44, premium: true)),
        );

        expect(find.byType(SvgPicture), findsOneWidget);
        // The person takes about half of the picture (40), not of the 44.
        expect(tester.getSize(find.byType(SvgPicture)), const Size(20, 20));
      },
    );
  });
}
