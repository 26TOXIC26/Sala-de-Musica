import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:flutter_test/flutter_test.dart';

// The shadows of Figma, read from Figma on 2026-10-20:
//   cards of the Settings frame:  drop shadow 0 4 12, black at 15%
//   shadow above the bottom bar:  drop shadow 0 -4 20, black at 40%
//   large primary button:         drop shadow 0 5 14, teal-glow (cyan at 20%)
//   small controls (Profile):      drop shadow 0 1 2, black at 5%
//   big avatar (Profile):          drop shadow 0 4 20, cyan at 25%
//
// Figma blurs like a web page: sigma = blur / 2. Flutter has another formula
// (sigma = 0.57735 * blurRadius + 0.5), so `AppShadows` must not copy the Figma
// number. `blurSigma` is the real width of the blur in Flutter, so we test it.

void main() {
  group('AppShadows', () {
    test('card is Figma 0 4 12 at 15% black', () {
      final shadow = AppShadows.card.single;

      expect(shadow.offset, const Offset(0, 4));
      expect(shadow.blurSigma, closeTo(12 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color.a, closeTo(0.15, 0.005));
      expect(shadow.color.toARGB32() & 0x00FFFFFF, 0, reason: 'black');
    });

    test('primaryGlow is Figma 0 5 14 in the color teal-glow', () {
      final shadow = AppShadows.primaryGlow.single;

      expect(shadow.offset, const Offset(0, 5));
      expect(shadow.blurSigma, closeTo(14 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color, AppColors.effectTealGlow);
    });

    test('heroCard is Figma 0 25 50, spread -12, at 25% black', () {
      final shadow = AppShadows.heroCard.single;

      expect(shadow.offset, const Offset(0, 25));
      expect(shadow.blurSigma, closeTo(50 / 2, 0.01));
      expect(shadow.spreadRadius, -12);
      expect(shadow.color.a, closeTo(0.25, 0.005));
      expect(shadow.color.toARGB32() & 0x00FFFFFF, 0, reason: 'black');
    });

    test('floating is Figma 0 2 4 (spread -2) and 0 4 6 (spread -1), 10%', () {
      final shadows = AppShadows.floating;

      expect(shadows, hasLength(2));
      expect(shadows[0].offset, const Offset(0, 2));
      expect(shadows[0].blurSigma, closeTo(4 / 2, 0.01));
      expect(shadows[0].spreadRadius, -2);
      expect(shadows[1].offset, const Offset(0, 4));
      expect(shadows[1].blurSigma, closeTo(6 / 2, 0.01));
      expect(shadows[1].spreadRadius, -1);
      for (final shadow in shadows) {
        expect(shadow.color.a, closeTo(0.10, 0.005));
        expect(shadow.color.toARGB32() & 0x00FFFFFF, 0, reason: 'black');
      }
    });

    test('subtle is Figma 0 1 2 at 5% black', () {
      final shadow = AppShadows.subtle.single;

      expect(shadow.offset, const Offset(0, 1));
      expect(shadow.blurSigma, closeTo(2 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color.a, closeTo(0.05, 0.005));
      expect(shadow.color.toARGB32() & 0x00FFFFFF, 0, reason: 'black');
    });

    test('avatarGlow is Figma 0 4 20 in the main cyan at 25%', () {
      final shadow = AppShadows.avatarGlow.single;

      expect(shadow.offset, const Offset(0, 4));
      expect(shadow.blurSigma, closeTo(20 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color.a, closeTo(0.25, 0.005));
      expect(
        shadow.color.toARGB32() & 0x00FFFFFF,
        AppColors.actionPrimary.toARGB32() & 0x00FFFFFF,
        reason: 'the main cyan',
      );
    });

    test('bottomBar is Figma 0 -4 20 at 40% black', () {
      final shadow = AppShadows.bottomBar.single;

      expect(shadow.offset, const Offset(0, -4));
      expect(shadow.blurSigma, closeTo(20 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color.a, closeTo(0.40, 0.005));
      expect(shadow.color.toARGB32() & 0x00FFFFFF, 0, reason: 'black');
    });

    test(
      'miniPlayer is Figma 0 4 6 (spread -4) and 0 10 15 (spread -3), 10%',
      () {
        final shadows = AppShadows.miniPlayer;

        expect(shadows, hasLength(2));
        expect(shadows[0].offset, const Offset(0, 4));
        expect(shadows[0].blurSigma, closeTo(6 / 2, 0.01));
        expect(shadows[0].spreadRadius, -4);
        expect(shadows[1].offset, const Offset(0, 10));
        expect(shadows[1].blurSigma, closeTo(15 / 2, 0.01));
        expect(shadows[1].spreadRadius, -3);
        for (final shadow in shadows) {
          expect(shadow.color.a, closeTo(0.10, 0.005));
          expect(shadow.color.toARGB32() & 0x00FFFFFF, 0, reason: 'black');
        }
      },
    );

    test('createButtonGlow is Figma 0 2 4 in the main cyan at 25%', () {
      final shadow = AppShadows.createButtonGlow.single;

      expect(shadow.offset, const Offset(0, 2));
      expect(shadow.blurSigma, closeTo(4 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color.a, closeTo(0.25, 0.005));
      expect(
        shadow.color.toARGB32() & 0x00FFFFFF,
        AppColors.actionPrimary.toARGB32() & 0x00FFFFFF,
        reason: 'the main cyan',
      );
    });

    test('ring is a line of 2 in the color that it gets, with no blur', () {
      final shadow = AppShadows.ring(AppColors.surfaceCard).single;

      expect(shadow.color, AppColors.surfaceCard);
      expect(shadow.spreadRadius, 2);
      expect(shadow.offset, Offset.zero);
      expect(shadow.blurRadius, 0);
    });

    test('buttonLift is Figma 0 1 1 in black at 5%', () {
      final shadow = AppShadows.buttonLift.single;

      expect(shadow.offset, const Offset(0, 1));
      expect(shadow.blurSigma, closeTo(1 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color.toARGB32(), 0x0D000000);
    });

    test('quickActionGlow is Figma 0 2 3 in the main cyan at 20%', () {
      final shadow = AppShadows.quickActionGlow.single;

      expect(shadow.offset, const Offset(0, 2));
      expect(shadow.blurSigma, closeTo(3 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color.a, closeTo(0.20, 0.005));
      expect(
        shadow.color.toARGB32() & 0x00FFFFFF,
        AppColors.actionPrimary.toARGB32() & 0x00FFFFFF,
        reason: 'the main cyan',
      );
    });

    test('playButtonGlow is Figma 0 2 8 in the main cyan at 25%', () {
      final shadow = AppShadows.playButtonGlow.single;

      expect(shadow.offset, const Offset(0, 2));
      expect(shadow.blurSigma, closeTo(8 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color.a, closeTo(0.25, 0.005));
      expect(
        shadow.color.toARGB32() & 0x00FFFFFF,
        AppColors.actionPrimary.toARGB32() & 0x00FFFFFF,
        reason: 'the main cyan',
      );
    });

    test('coverCard is Figma 0 12 32, spread -4, at 65% black', () {
      final shadow = AppShadows.coverCard.single;

      expect(shadow.offset, const Offset(0, 12));
      expect(shadow.blurSigma, closeTo(32 / 2, 0.01));
      expect(shadow.spreadRadius, -4);
      expect(shadow.color.a, closeTo(0.65, 0.005));
      expect(shadow.color.toARGB32() & 0x00FFFFFF, 0, reason: 'black');
    });

    test('largePlayGlow is Figma 0 4 20 in the main cyan at 35%', () {
      final shadow = AppShadows.largePlayGlow.single;

      expect(shadow.offset, const Offset(0, 4));
      expect(shadow.blurSigma, closeTo(20 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color.a, closeTo(0.35, 0.005));
      expect(
        shadow.color.toARGB32() & 0x00FFFFFF,
        AppColors.actionPrimary.toARGB32() & 0x00FFFFFF,
        reason: 'the main cyan',
      );
    });

    test('scrubberGlow is Figma 0 2 8 in the main cyan at 40%', () {
      final shadow = AppShadows.scrubberGlow.single;

      expect(shadow.offset, const Offset(0, 2));
      expect(shadow.blurSigma, closeTo(8 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color.a, closeTo(0.40, 0.005));
      expect(
        shadow.color.toARGB32() & 0x00FFFFFF,
        AppColors.actionPrimary.toARGB32() & 0x00FFFFFF,
        reason: 'the main cyan',
      );
    });

    test('playerHeader is Figma 0 4 16, spread -2, at 45% black', () {
      final shadow = AppShadows.playerHeader.single;

      expect(shadow.offset, const Offset(0, 4));
      expect(shadow.blurSigma, closeTo(16 / 2, 0.01));
      expect(shadow.spreadRadius, -2);
      expect(shadow.color.a, closeTo(0.45, 0.005));
      expect(shadow.color.toARGB32() & 0x00FFFFFF, 0, reason: 'black');
    });

    test('faceRing is a ring of 2 in the page color, with no blur', () {
      final shadow = AppShadows.faceRing.single;

      expect(shadow.offset, Offset.zero);
      expect(shadow.blurRadius, 0);
      expect(shadow.spreadRadius, 2);
      expect(shadow.color, AppColors.backgroundPage);
    });
  });

  group('the shadows of the review page (4.11)', () {
    test('reviewHero is Figma 0 4 20, spread -2, at 50% black', () {
      final shadow = AppShadows.reviewHero.single;

      expect(shadow.offset, const Offset(0, 4));
      expect(shadow.blurSigma, closeTo(20 / 2, 0.01));
      expect(shadow.spreadRadius, -2);
      expect(shadow.color.a, closeTo(0.50, 0.005));
      expect(shadow.color.toARGB32() & 0x00FFFFFF, 0, reason: 'black');
    });

    test('reviewBottomBar is Figma 0 -4 10 at 40% black', () {
      final shadow = AppShadows.reviewBottomBar.single;

      expect(shadow.offset, const Offset(0, -4));
      expect(shadow.blurSigma, closeTo(10 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color.a, closeTo(0.40, 0.005));
      expect(shadow.color.toARGB32() & 0x00FFFFFF, 0, reason: 'black');
    });

    test('launchButtonGlow is Figma 0 4 8 in the main cyan at 35%', () {
      final shadow = AppShadows.launchButtonGlow.single;

      expect(shadow.offset, const Offset(0, 4));
      expect(shadow.blurSigma, closeTo(8 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color.a, closeTo(0.35, 0.005));
      expect(
        shadow.color.toARGB32() & 0x00FFFFFF,
        AppColors.actionPrimary.toARGB32() & 0x00FFFFFF,
        reason: 'the main cyan',
      );
    });
  });

  group('the shadows of the live room (4.13)', () {
    test('liveHeader is Figma 0 1 4 at 4% black', () {
      final shadow = AppShadows.liveHeader.single;

      expect(shadow.offset, const Offset(0, 1));
      expect(shadow.blurSigma, closeTo(4 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color.a, closeTo(0.04, 0.005));
      expect(shadow.color.toARGB32() & 0x00FFFFFF, 0, reason: 'black');
    });

    test(
      'liveCover is two shadows: 0 20 25 with a spread of -5 and 0 8 10 with a '
      'spread of -6, both at 10% black',
      () {
        final shadows = AppShadows.liveCover;

        expect(shadows, hasLength(2));
        expect(shadows[0].offset, const Offset(0, 20));
        expect(shadows[0].blurSigma, closeTo(25 / 2, 0.01));
        expect(shadows[0].spreadRadius, -5);
        expect(shadows[1].offset, const Offset(0, 8));
        expect(shadows[1].blurSigma, closeTo(10 / 2, 0.01));
        expect(shadows[1].spreadRadius, -6);
        for (final shadow in shadows) {
          expect(shadow.color.a, closeTo(0.10, 0.005));
          expect(shadow.color.toARGB32() & 0x00FFFFFF, 0, reason: 'black');
        }
      },
    );
  });

  group('the shadows of the playlist editor (5.8)', () {
    test('addTrackGlow is Figma 0 4 8 in the main cyan at 30%', () {
      final shadow = AppShadows.addTrackGlow.single;

      expect(shadow.offset, const Offset(0, 4));
      expect(shadow.blurSigma, closeTo(8 / 2, 0.01));
      expect(shadow.spreadRadius, 0);
      expect(shadow.color.a, closeTo(0.30, 0.005));
      expect(
        shadow.color.toARGB32() & 0x00FFFFFF,
        AppColors.actionPrimary.toARGB32() & 0x00FFFFFF,
        reason: 'the main cyan',
      );
    });

    test(
      'collaboratorFace is a ring of 1 in the card color and 0 1 2 at 5% black',
      () {
        final shadows = AppShadows.collaboratorFace;

        expect(shadows, hasLength(2));
        expect(shadows[0].offset, Offset.zero);
        expect(shadows[0].blurRadius, 0);
        expect(shadows[0].spreadRadius, 1);
        expect(shadows[0].color, AppColors.surfaceCard);
        expect(shadows[1].offset, const Offset(0, 1));
        expect(shadows[1].blurSigma, closeTo(2 / 2, 0.01));
        expect(shadows[1].color.a, closeTo(0.05, 0.005));
        expect(shadows[1].color.toARGB32() & 0x00FFFFFF, 0, reason: 'black');
      },
    );

    test('collaboratorMore is the ring only: no shadow under it', () {
      final shadow = AppShadows.collaboratorMore.single;

      expect(shadow.offset, Offset.zero);
      expect(shadow.blurRadius, 0);
      expect(shadow.spreadRadius, 1);
      expect(shadow.color, AppColors.surfaceCard);
    });
  });
}
