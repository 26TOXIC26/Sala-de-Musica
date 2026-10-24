import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/track_artwork.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _page(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(alignment: Alignment.topLeft, child: child),
    ),
  );
}

void main() {
  testWidgets('it is 48 x 48 with round corners of 8', (tester) async {
    await tester.pumpWidget(_page(const TrackArtwork()));

    expect(tester.getSize(find.byType(TrackArtwork)), const Size(48, 48));
    final clip = tester.widget<ClipRRect>(find.byType(ClipRRect));
    expect(clip.borderRadius, BorderRadius.circular(8));
  });

  testWidgets('another size and radius', (tester) async {
    await tester.pumpWidget(_page(const TrackArtwork(size: 96, radius: 12)));

    expect(tester.getSize(find.byType(TrackArtwork)), const Size(96, 96));
    expect(
      tester.widget<ClipRRect>(find.byType(ClipRRect)).borderRadius,
      BorderRadius.circular(12),
    );
  });

  testWidgets('no address: a music note, soft, on a dark square (no picture)', (
    tester,
  ) async {
    await tester.pumpWidget(_page(const TrackArtwork()));

    expect(find.byType(Image), findsNothing);
    final note = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(note.bytesLoader.toString(), contains('music_note.svg'));
    expect(
      note.colorFilter,
      const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
    );
    final square = find.descendant(
      of: find.byType(TrackArtwork),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is ColoredBox && widget.color == AppColors.surfaceRaised,
      ),
    );
    expect(square, findsOneWidget);
  });

  testWidgets('an empty address is no picture too', (tester) async {
    await tester.pumpWidget(_page(const TrackArtwork(url: '')));

    expect(find.byType(Image), findsNothing);
    expect(find.byType(SvgPicture), findsOneWidget);
  });

  testWidgets('an address: the picture fills the square', (tester) async {
    await tester.pumpWidget(
      _page(const TrackArtwork(url: 'https://example.com/cover.jpg')),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.fit, BoxFit.cover);
    expect(image.image, isA<NetworkImage>());
    expect((image.image as NetworkImage).url, 'https://example.com/cover.jpg');
  });

  testWidgets('a picture that cannot be loaded shows the note', (tester) async {
    await tester.pumpWidget(
      _page(const TrackArtwork(url: 'https://example.com/cover.jpg')),
    );
    await tester.pump();
    await tester.pump();

    // (The test window refuses every download: the same as a wrong address.)
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
