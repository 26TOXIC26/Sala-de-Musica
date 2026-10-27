import 'dart:async';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/features/playlists/remove_track_sheet.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_bottom_sheet.dart';
import 'package:app/shared/widgets/secondary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The sheet *Remove song* (mini phase 5.10): the menu of the three dots of a song. Figma has
// no frame for it: it is the sheet frame, the song, a sentence and the *danger* button.

/// A page with one button that opens the sheet. [result] gets what the sheet closed with.
Future<void> _open(
  WidgetTester tester, {
  required Future<void> Function() onRemove,
  String title = 'Resonance',
  String artist = 'HOME',
  List<bool?>? result,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final closed = await showRemoveTrackSheet(
                context,
                title: title,
                artist: artist,
                onRemove: onRemove,
              );
              result?.add(closed);
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Finder get _button => find.ancestor(
  of: find.text('Remove from playlist'),
  matching: find.byType(SecondaryButton),
);

void main() {
  setUpAll(loadAppFonts);

  group('what the sheet says', () {
    testWidgets('the title of the sheet, the song, a sentence and the button', (
      tester,
    ) async {
      await _open(tester, onRemove: () async {});

      expect(find.text('Remove song'), findsOneWidget);
      expect(find.text('Resonance'), findsOneWidget);
      expect(find.text('HOME'), findsOneWidget);
      expect(
        find.text('It will be taken out of the playlist for everybody in it.'),
        findsOneWidget,
      );
      expect(find.text('Remove from playlist'), findsOneWidget);
      expect(find.byType(AppBanner), findsNothing);
    });

    testWidgets('the button is the danger button of Settings', (tester) async {
      await _open(tester, onRemove: () async {});

      expect(
        tester.widget<SecondaryButton>(_button).kind,
        SecondaryButtonKind.danger,
      );
      expect(tester.widget<SecondaryButton>(_button).isLoading, isFalse);
    });

    testWidgets('the words are 20 from the sides; the gaps are 0, 16 and 24', (
      tester,
    ) async {
      await _open(tester, onRemove: () async {});

      final title = tester.getRect(find.text('Resonance'));
      final artist = tester.getRect(find.text('HOME'));
      final sentence = tester.getRect(
        find.text('It will be taken out of the playlist for everybody in it.'),
      );
      final button = tester.getRect(_button);
      expect(title.left, 20);
      expect(artist.left, 20);
      expect(sentence.left, 20);
      expect(button.left, 20);
      expect(button.right, 370);
      expect(artist.top - title.bottom, 0);
      expect(sentence.top - artist.bottom, 16);
      expect(button.top - sentence.bottom, 24);
      expect(title.height, 20);
    });

    testWidgets('the song is bold, the artist and the sentence are soft', (
      tester,
    ) async {
      await _open(tester, onRemove: () async {});

      final title = styleOf(tester, 'Resonance');
      expect(title.fontWeight, FontWeight.w600);
      expect(title.fontSize, 14);
      expect(title.height, closeTo(20 / 14, 0.001));
      expect(title.letterSpacing, 0.14);
      final artist = styleOf(tester, 'HOME');
      expect(artist.fontSize, 12);
      expect(artist.color, AppColors.textSoft);
      expect(artist.letterSpacing, 0.12);
      final sentence = styleOf(
        tester,
        'It will be taken out of the playlist for everybody in it.',
      );
      expect(sentence.fontSize, 12);
      expect(sentence.color, AppColors.textSoft);
      expect(sentence.letterSpacing, 0.12);
    });

    testWidgets('a long title takes 2 lines at most, a long artist 1, both '
        'cut with …', (tester) async {
      final long = List.filled(30, 'Endless').join(' ');
      await _open(tester, onRemove: () async {}, title: long, artist: long);

      expect(tester.getSize(find.text(long).first).height, 40);
      expect(tester.getSize(find.text(long).last).height, 18);
      expect(
        tester.widget<Text>(find.text(long).first).overflow,
        TextOverflow.ellipsis,
      );
      expect(
        tester.widget<Text>(find.text(long).last).overflow,
        TextOverflow.ellipsis,
      );
    });

    testWidgets(
      'the sheet is as high as its content (Figma has no frame for it)',
      (tester) async {
        await _open(tester, onRemove: () async {});

        // The handle's space, the top bar, 24 above the words, the words, the button, and the
        // space under it.
        expect(tester.getSize(find.byType(AppBottomSheet)).height, 320);
      },
    );
  });

  group('Remove from playlist', () {
    testWidgets('asks onRemove once, closes the sheet with true', (
      tester,
    ) async {
      var calls = 0;
      final result = <bool?>[];
      await _open(tester, onRemove: () async => calls++, result: result);

      await tester.tap(find.text('Remove from playlist'));
      await tester.pumpAndSettle();

      expect(calls, 1);
      expect(result, [true]);
      expect(find.text('Remove song'), findsNothing);
    });

    testWidgets('while it waits: a spinner, a second tap does nothing, and the '
        'sheet cannot be closed', (tester) async {
      final answer = Completer<void>();
      var calls = 0;
      final result = <bool?>[];
      await _open(
        tester,
        result: result,
        onRemove: () {
          calls++;
          return answer.future;
        },
      );

      await tester.tap(find.text('Remove from playlist'));
      await tester.pump();
      expect(tester.widget<SecondaryButton>(_button).isLoading, isTrue);
      await tester.tap(_button, warnIfMissed: false);
      await tester.pump();
      // The dimmed page and the back button do nothing.
      await tester.tapAt(const Offset(195, 20));
      // (The spinner never settles: wait a fixed time.)
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Remove song'), findsOneWidget);
      expect(calls, 1);

      answer.complete();
      await tester.pumpAndSettle();
      expect(find.text('Remove song'), findsNothing);
      expect(result, [true]);
    });

    testWidgets('a problem: a red banner with the sentence, the sheet stays, '
        'and the button works again', (tester) async {
      var calls = 0;
      final result = <bool?>[];
      await _open(
        tester,
        result: result,
        onRemove: () async {
          calls++;
          if (calls == 1) {
            throw ApiException.fromResponse(
              statusCode: 403,
              body: {
                'error':
                    'You do not have editor permissions for this licensed '
                    'playlist.',
              },
            );
          }
        },
      );

      await tester.tap(find.text('Remove from playlist'));
      await tester.pumpAndSettle();

      expect(find.byType(AppBanner), findsOneWidget);
      expect(
        tester.widget<AppBanner>(find.byType(AppBanner)).message,
        'You do not have editor permissions for this licensed playlist.',
      );
      expect(
        tester.widget<AppBanner>(find.byType(AppBanner)).kind,
        AppBannerKind.error,
      );
      expect(find.text('Remove song'), findsOneWidget);
      expect(tester.widget<SecondaryButton>(_button).isLoading, isFalse);
      // The banner is 20 above the button.
      expect(
        tester.getRect(_button).top -
            tester.getRect(find.byType(AppBanner)).bottom,
        20,
      );

      await tester.tap(find.text('Remove from playlist'));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(result, [true]);
    });

    testWidgets('a problem that is not an ApiException still gets a banner', (
      tester,
    ) async {
      await _open(tester, onRemove: () async => throw StateError('boom'));

      await tester.tap(find.text('Remove from playlist'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<AppBanner>(find.byType(AppBanner)).message,
        ApiException.from(StateError('boom')).message,
      );
    });

    testWidgets('the banner goes away when the user tries again', (
      tester,
    ) async {
      final answer = Completer<void>();
      var calls = 0;
      await _open(
        tester,
        onRemove: () {
          calls++;
          if (calls == 1) throw StateError('boom');
          return answer.future;
        },
      );
      await tester.tap(find.text('Remove from playlist'));
      await tester.pumpAndSettle();
      expect(find.byType(AppBanner), findsOneWidget);

      await tester.tap(find.text('Remove from playlist'));
      await tester.pump();

      expect(find.byType(AppBanner), findsNothing);
      answer.complete();
      await tester.pumpAndSettle();
    });
  });

  group('closing', () {
    testWidgets('the arrow closes the sheet with null and removes nothing', (
      tester,
    ) async {
      var calls = 0;
      final result = <bool?>[];
      await _open(tester, onRemove: () async => calls++, result: result);

      await tester.tap(iconNamed('chevron_down.svg'));
      await tester.pumpAndSettle();

      expect(find.text('Remove song'), findsNothing);
      expect(result, [null]);
      expect(calls, 0);
    });
  });
}
