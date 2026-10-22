import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/google_rendered_button.dart';
import 'package:app/shared/widgets/google_web_button.dart';
import 'package:app/shared/widgets/labeled_divider.dart';
import 'package:app/shared/widgets/social_button.dart';
import 'package:app/shared/widgets/social_sign_in.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_google_sign_in_service.dart';
import '../../helpers/load_fonts.dart';

// The numbers come from the "Social sign in" frame of Figma (350 x 83). Figma has
// a Google and a Facebook button side by side (169 pixels each); we dropped the
// Facebook one (decision D2), so the Google button has the whole width.

Widget _page(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 350, child: child),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('is 83 pixels high: the line, 20 pixels, and the button', (
    tester,
  ) async {
    await tester.pumpWidget(_page(SocialSignIn(onGoogle: () {})));

    expect(tester.getSize(find.byType(SocialSignIn)), const Size(350, 83));
    expect(
      tester.getRect(find.byType(LabeledDivider)),
      const Rect.fromLTWH(0, 0, 350, 15),
    );
    // 20 pixels under the line, and as wide as the block (Figma: 169, next to
    // the Facebook button that we dropped).
    expect(
      tester.getRect(find.byType(SocialButton)),
      const Rect.fromLTWH(0, 35, 350, 48),
    );
  });

  testWidgets('the button calls its action', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_page(SocialSignIn(onGoogle: () => taps++)));

    await tester.tap(find.text('Google'));

    expect(taps, 1);
  });

  testWidgets('has the texts of Figma, and no Facebook', (tester) async {
    await tester.pumpWidget(_page(SocialSignIn(onGoogle: () {})));

    expect(find.text('OR CONNECT WITH'), findsOneWidget);
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('Facebook'), findsNothing);
  });

  testWidgets(
    'the Welcome look: a quieter line and a darker button, same size',
    (tester) async {
      await tester.pumpWidget(
        _page(
          SocialSignIn(
            onGoogle: () {},
            dividerColor: AppColors.textMuted,
            dividerGap: 16,
            buttonBackground: AppColors.surfaceChip,
          ),
        ),
      );

      expect(tester.getSize(find.byType(SocialSignIn)), const Size(350, 83));
      final divider = tester.widget<LabeledDivider>(
        find.byType(LabeledDivider),
      );
      expect(divider.color, AppColors.textMuted);
      expect(divider.gap, 16);
      expect(
        tester.widget<SocialButton>(find.byType(SocialButton)).background,
        AppColors.surfaceChip,
      );
    },
  );

  testWidgets('without a look it is the one of the forms', (tester) async {
    await tester.pumpWidget(_page(SocialSignIn(onGoogle: () {})));

    final divider = tester.widget<LabeledDivider>(find.byType(LabeledDivider));
    expect(divider.color, AppColors.textSoft);
    expect(divider.gap, 14);
    expect(
      tester.widget<SocialButton>(find.byType(SocialButton)).background,
      isNull,
    );
  });

  testWidgets('a button with no action ignores taps and looks pale', (
    tester,
  ) async {
    await tester.pumpWidget(_page(SocialSignIn(onGoogle: null)));

    final button = tester.widget<SocialButton>(find.byType(SocialButton));
    expect(button.onPressed, isNull);
    expect(button.isLoading, isFalse);
  });

  group('the Google button of the web', () {
    final googleButton = find.byKey(renderedGoogleButtonKey);

    GoogleWebSignIn web(FakeGoogleSignInService google) {
      return GoogleWebSignIn(
        ready: google.ready,
        tokens: google.tokens,
        onToken: (_) {},
      );
    }

    testWidgets('replaces our Google button, in the same place and with the '
        'same size', (tester) async {
      final google = FakeGoogleSignInService(needsRenderedButton: true);
      await tester.pumpWidget(
        _page(SocialSignIn(onGoogle: () {}, googleWeb: web(google))),
      );
      await tester.pump();

      expect(googleButton, findsOneWidget);
      expect(find.text('Google'), findsNothing);
      expect(tester.getSize(find.byType(SocialSignIn)), const Size(350, 83));
      expect(
        tester.getRect(find.byType(GoogleWebButton)),
        const Rect.fromLTWH(0, 35, 350, 48),
      );
      // Google draws it as wide as the block.
      expect(tester.getSize(googleButton).width, 350);
    });

    testWidgets('without googleWeb nothing changes', (tester) async {
      await tester.pumpWidget(_page(SocialSignIn(onGoogle: () {})));
      await tester.pump();

      expect(googleButton, findsNothing);
      expect(find.text('Google'), findsOneWidget);
    });

    testWidgets('while Google signs in, our button shows its spinner', (
      tester,
    ) async {
      final google = FakeGoogleSignInService(needsRenderedButton: true);
      await tester.pumpWidget(
        _page(
          SocialSignIn(onGoogle: null, isLoading: true, googleWeb: web(google)),
        ),
      );
      await tester.pump();

      expect(googleButton, findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets(
      'a spinner is always on our own button, even if the page forgot '
      'to take the action away',
      (tester) async {
        final google = FakeGoogleSignInService(needsRenderedButton: true);
        await tester.pumpWidget(
          _page(
            SocialSignIn(
              onGoogle: () {},
              isLoading: true,
              googleWeb: web(google),
            ),
          ),
        );
        await tester.pump();

        expect(googleButton, findsNothing);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      },
    );

    testWidgets('a page that is busy (no action for Google) shows our pale '
        'button', (tester) async {
      final google = FakeGoogleSignInService(needsRenderedButton: true);
      await tester.pumpWidget(
        _page(SocialSignIn(onGoogle: null, googleWeb: web(google))),
      );
      await tester.pump();

      expect(googleButton, findsNothing);
      expect(find.text('Google'), findsOneWidget);
    });
  });

  testWidgets('`isLoading` puts a spinner on the button, in place of its text', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(SocialSignIn(onGoogle: null, isLoading: true)),
    );

    expect(
      tester.widget<SocialButton>(find.byType(SocialButton)).isLoading,
      isTrue,
    );
    // The spinner takes the place of the text: the text is still there (so the
    // button keeps its size) but it is not seen.
    final opacity = tester
        .widget<Opacity>(
          find
              .ancestor(of: find.text('Google'), matching: find.byType(Opacity))
              .first,
        )
        .opacity;
    expect(opacity, 0);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
