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

// The numbers come from the "Social sign in" frame of Figma (350 x 83).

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

  testWidgets('is 83 pixels high: the line, 20 pixels, and the 2 buttons', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(SocialSignIn(onGoogle: () {}, onFacebook: () {})),
    );

    expect(tester.getSize(find.byType(SocialSignIn)), const Size(350, 83));
    expect(
      tester.getRect(find.byType(LabeledDivider)),
      const Rect.fromLTWH(0, 0, 350, 15),
    );
    final buttons = find.byType(SocialButton);
    expect(buttons, findsNWidgets(2));
    // 20 pixels under the line, 169 wide each, 12 pixels between them.
    expect(tester.getRect(buttons.at(0)), const Rect.fromLTWH(0, 35, 169, 48));
    expect(
      tester.getRect(buttons.at(1)),
      const Rect.fromLTWH(181, 35, 169, 48),
    );
  });

  testWidgets('each button calls its own action', (tester) async {
    final taps = <String>[];
    await tester.pumpWidget(
      _page(
        SocialSignIn(
          onGoogle: () => taps.add('google'),
          onFacebook: () => taps.add('facebook'),
        ),
      ),
    );

    await tester.tap(find.text('Google'));
    await tester.tap(find.text('Facebook'));

    expect(taps, ['google', 'facebook']);
  });

  testWidgets('has the texts of Figma', (tester) async {
    await tester.pumpWidget(
      _page(SocialSignIn(onGoogle: () {}, onFacebook: () {})),
    );

    expect(find.text('OR CONNECT WITH'), findsOneWidget);
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('Facebook'), findsOneWidget);
  });

  testWidgets(
    'the Welcome look: a quieter line and darker buttons, same size',
    (tester) async {
      await tester.pumpWidget(
        _page(
          SocialSignIn(
            onGoogle: () {},
            onFacebook: () {},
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
      for (final button in tester.widgetList<SocialButton>(
        find.byType(SocialButton),
      )) {
        expect(button.background, AppColors.surfaceChip);
      }
    },
  );

  testWidgets('without a look it is the one of the forms', (tester) async {
    await tester.pumpWidget(
      _page(SocialSignIn(onGoogle: () {}, onFacebook: () {})),
    );

    final divider = tester.widget<LabeledDivider>(find.byType(LabeledDivider));
    expect(divider.color, AppColors.textSoft);
    expect(divider.gap, 14);
    for (final button in tester.widgetList<SocialButton>(
      find.byType(SocialButton),
    )) {
      expect(button.background, isNull);
    }
  });

  testWidgets('a button with no action ignores taps and looks pale', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _page(SocialSignIn(onGoogle: null, onFacebook: () => taps++)),
    );

    final buttons = tester
        .widgetList<SocialButton>(find.byType(SocialButton))
        .toList();
    expect(buttons[0].onPressed, isNull);
    expect(buttons[1].onPressed, isNotNull);
    await tester.tap(find.text('Google'), warnIfMissed: false);
    await tester.tap(find.text('Facebook'));
    expect(taps, 1);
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
        _page(
          SocialSignIn(
            onGoogle: () {},
            onFacebook: () {},
            googleWeb: web(google),
          ),
        ),
      );
      await tester.pump();

      expect(googleButton, findsOneWidget);
      expect(find.text('Google'), findsNothing);
      expect(find.text('Facebook'), findsOneWidget);
      expect(tester.getSize(find.byType(SocialSignIn)), const Size(350, 83));
      expect(
        tester.getRect(find.byType(GoogleWebButton)),
        const Rect.fromLTWH(0, 35, 169, 48),
      );
    });

    testWidgets('without googleWeb nothing changes', (tester) async {
      await tester.pumpWidget(
        _page(SocialSignIn(onGoogle: () {}, onFacebook: () {})),
      );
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
          SocialSignIn(
            onGoogle: null,
            onFacebook: null,
            loading: SocialProvider.google,
            googleWeb: web(google),
          ),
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
              onFacebook: () {},
              loading: SocialProvider.google,
              googleWeb: web(google),
            ),
          ),
        );
        await tester.pump();

        expect(googleButton, findsNothing);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      },
    );

    testWidgets('while Facebook signs in, our pale Google button is shown (the '
        'button of Google cannot be pale)', (tester) async {
      final google = FakeGoogleSignInService(needsRenderedButton: true);
      await tester.pumpWidget(
        _page(
          SocialSignIn(
            onGoogle: null,
            onFacebook: null,
            loading: SocialProvider.facebook,
            googleWeb: web(google),
          ),
        ),
      );
      await tester.pump();

      expect(googleButton, findsNothing);
      expect(find.text('Google'), findsOneWidget);
    });

    testWidgets('a page that is busy (no action for Google) shows our pale '
        'button', (tester) async {
      final google = FakeGoogleSignInService(needsRenderedButton: true);
      await tester.pumpWidget(
        _page(
          SocialSignIn(
            onGoogle: null,
            onFacebook: null,
            googleWeb: web(google),
          ),
        ),
      );
      await tester.pump();

      expect(googleButton, findsNothing);
      expect(find.text('Google'), findsOneWidget);
    });
  });

  testWidgets('`loading` puts a spinner on one button only', (tester) async {
    await tester.pumpWidget(
      _page(
        SocialSignIn(
          onGoogle: null,
          onFacebook: null,
          loading: SocialProvider.facebook,
        ),
      ),
    );

    final buttons = tester
        .widgetList<SocialButton>(find.byType(SocialButton))
        .toList();
    expect(buttons[0].isLoading, isFalse);
    expect(buttons[1].isLoading, isTrue);
    // The spinner takes the place of the text: the text is still there (so the
    // button keeps its size) but it is not seen.
    double opacityOf(String label) => tester
        .widget<Opacity>(
          find
              .ancestor(of: find.text(label), matching: find.byType(Opacity))
              .first,
        )
        .opacity;
    expect(opacityOf('Facebook'), 0);
    expect(opacityOf('Google'), 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
