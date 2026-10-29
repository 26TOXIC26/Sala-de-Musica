import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/profile/photo_field.dart';
import 'package:app/features/profile/photo_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The sheet *Profile photo* and the field *Profile photo* of the Edit profile page (mini phase
// 8.3). Figma has neither: the sheet is the one of the other pages with rows that look like the
// fields of the form. What the page does with them is in `edit_profile_photo_test.dart`.

/// Opens the sheet over a page with one button, and keeps what the sheet gives back.
class _Opener extends StatefulWidget {
  const _Opener({required this.hasPhoto, required this.canTakePhoto});

  final bool hasPhoto;
  final bool canTakePhoto;

  @override
  State<_Opener> createState() => _OpenerState();
}

class _OpenerState extends State<_Opener> {
  String answer = 'nothing yet';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextButton(
          onPressed: () async {
            final choice = await showPhotoSheet(
              context,
              hasPhoto: widget.hasPhoto,
              canTakePhoto: widget.canTakePhoto,
            );
            setState(() => answer = '$choice');
          },
          child: const Text('open'),
        ),
        Text(answer),
      ],
    );
  }
}

Future<void> _openSheet(
  WidgetTester tester, {
  bool hasPhoto = false,
  bool canTakePhoto = true,
}) async {
  tester.view.physicalSize = const Size(390, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: _Opener(hasPhoto: hasPhoto, canTakePhoto: canTakePhoto),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

/// The color filter of the icon of a row of the sheet (an SVG file of `assets/icons`).
ColorFilter? _iconFilter(WidgetTester tester, String file) {
  return tester.widgetList<SvgPicture>(find.byType(SvgPicture)).firstWhere((
    svg,
  ) {
    final loader = svg.bytesLoader;
    return loader is SvgAssetLoader && loader.assetName.endsWith(file);
  }).colorFilter;
}

void main() {
  setUpAll(loadAppFonts);

  group('the sheet', () {
    testWidgets('its title is Profile photo, with the arrow that closes it', (
      tester,
    ) async {
      await _openSheet(tester);

      expect(find.text('Profile photo'), findsOneWidget);
      expect(find.byTooltip('Close'), findsOneWidget);
    });

    testWidgets('a phone with no photo: gallery and camera, 56 high and 12 '
        'apart', (tester) async {
      await _openSheet(tester);

      final gallery = tester.getRect(
        find.bySemanticsLabel('Choose from gallery'),
      );
      final camera = tester.getRect(find.bySemanticsLabel('Take a photo'));
      expect(gallery.height, 56);
      expect(camera.height, 56);
      expect(camera.top - gallery.bottom, 12);
      expect(gallery.left, 20);
      expect(gallery.right, 370);
      expect(find.bySemanticsLabel('Remove photo'), findsNothing);
    });

    testWidgets('a user who has a photo also gets Remove photo, 12 under the '
        'camera, in the error color', (tester) async {
      await _openSheet(tester, hasPhoto: true);

      final camera = tester.getRect(find.bySemanticsLabel('Take a photo'));
      final remove = tester.getRect(find.bySemanticsLabel('Remove photo'));
      expect(remove.top - camera.bottom, 12);
      expect(remove.height, 56);
      expect(
        tester.widget<Text>(find.text('Remove photo')).style!.color,
        AppColors.textError,
      );
      expect(
        tester.widget<Text>(find.text('Take a photo')).style!.color,
        isNot(AppColors.textError),
      );
      // The icons follow: the trash is in the error color, the others in the soft one.
      const error = ColorFilter.mode(AppColors.textError, BlendMode.srcIn);
      const soft = ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn);
      expect(_iconFilter(tester, 'trash_20.svg'), error);
      expect(_iconFilter(tester, 'camera_20.svg'), soft);
      expect(_iconFilter(tester, 'image_20.svg'), soft);
    });

    testWidgets(
      'a browser has no camera: Choose a photo, and no Take a photo',
      (tester) async {
        await _openSheet(tester, canTakePhoto: false);

        expect(find.bySemanticsLabel('Choose a photo'), findsOneWidget);
        expect(find.bySemanticsLabel('Choose from gallery'), findsNothing);
        expect(find.bySemanticsLabel('Take a photo'), findsNothing);
      },
    );

    testWidgets('a browser with a photo: Choose a photo and Remove photo, 12 '
        'apart', (tester) async {
      await _openSheet(tester, canTakePhoto: false, hasPhoto: true);

      final choose = tester.getRect(find.bySemanticsLabel('Choose a photo'));
      final remove = tester.getRect(find.bySemanticsLabel('Remove photo'));
      expect(remove.top - choose.bottom, 12);
    });

    testWidgets('each row gives its choice and closes the sheet', (
      tester,
    ) async {
      for (final (label, choice) in [
        ('Choose from gallery', PhotoChoice.gallery),
        ('Take a photo', PhotoChoice.camera),
        ('Remove photo', PhotoChoice.remove),
      ]) {
        await _openSheet(tester, hasPhoto: true);

        await tester.tap(find.bySemanticsLabel(label));
        await tester.pumpAndSettle();

        expect(find.byType(PhotoSheet), findsNothing, reason: label);
        expect(find.text('$choice'), findsOneWidget, reason: label);
      }
    });

    testWidgets('the arrow closes it with nothing', (tester) async {
      await _openSheet(tester);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.byType(PhotoSheet), findsNothing);
      expect(find.text('null'), findsOneWidget);
    });

    testWidgets('every row is a button for a screen reader', (tester) async {
      await _openSheet(tester, hasPhoto: true);
      final handle = tester.ensureSemantics();

      for (final label in [
        'Choose from gallery',
        'Take a photo',
        'Remove photo',
      ]) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          matchesSemantics(label: label, isButton: true, hasTapAction: true),
          reason: label,
        );
      }
      handle.dispose();
    });
  });

  group('the field', () {
    Future<void> openField(
      WidgetTester tester, {
      required String status,
      VoidCallback? onPressed,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: PhotoField(status: status, onPressed: onPressed),
            ),
          ),
        ),
      );
    }

    testWidgets('it is 72 high like the other fields: a label, 6, and a box '
        'of 48', (tester) async {
      await openField(tester, status: 'Add a photo', onPressed: () {});

      expect(tester.getSize(find.byType(PhotoField)).height, 72);
      expect(find.text('Profile photo'), findsOneWidget);
      expect(find.text('Add a photo'), findsOneWidget);
    });

    testWidgets('a tap calls onPressed', (tester) async {
      var taps = 0;
      await openField(tester, status: 'Add a photo', onPressed: () => taps++);

      await tester.tap(find.text('Add a photo'));

      expect(taps, 1);
    });

    testWidgets('without onPressed it is pale (40%) and does nothing', (
      tester,
    ) async {
      await openField(tester, status: 'Add a photo');

      expect(tester.widget<Opacity>(find.byType(Opacity).first).opacity, 0.4);
      await tester.tap(find.text('Add a photo'));
      // (Nothing to check: the tap does not throw.)
    });

    testWidgets('a screen reader hears the label and the status as a button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await openField(tester, status: 'Change photo', onPressed: () {});

      expect(
        tester.getSemantics(
          find.bySemanticsLabel('Profile photo, Change photo'),
        ),
        matchesSemantics(
          label: 'Profile photo, Change photo',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('a long status ends with … (one line)', (tester) async {
      await openField(
        tester,
        status: 'A very very very very very very very very very long status',
        onPressed: () {},
      );

      expect(tester.getSize(find.byType(PhotoField)).height, 72);
    });
  });
}
