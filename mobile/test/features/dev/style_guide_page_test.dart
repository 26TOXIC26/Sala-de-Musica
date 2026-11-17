import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/dev/style_guide_page.dart';
import 'package:app/features/settings/linked_accounts_card.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/mini_player.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('describeColor', () {
    test('a solid color shows only its hex value', () {
      expect(describeColor(AppColors.actionPrimary), '#64ABB6');
      expect(describeColor(AppColors.backgroundPage), '#0D0E11');
    });

    test('a see-through color also shows its opacity', () {
      expect(describeColor(AppColors.surfaceTealTint), '#64ABB6 at 10%');
      expect(describeColor(AppColors.overlayDimmed), '#0D0E11 at 60%');
      expect(describeColor(AppColors.surfaceTransparent), '#0D0E11 at 0%');
    });
  });

  group('describeTextStyle', () {
    test('writes font, weight, size, line height and tracking', () {
      expect(
        describeTextStyle(AppText.title22),
        'Plus Jakarta Sans SemiBold · 22 px · line 28 · tracking -0.5',
      );
      expect(
        describeTextStyle(AppText.label),
        'Inter Medium · 12 px · line 16 · tracking 0.6',
      );
    });

    test('does not write the tracking when there is none', () {
      expect(
        describeTextStyle(AppText.body14),
        'Inter Regular · 14 px · line 22',
      );
    });

    test('writes Italic for an italic style', () {
      expect(
        describeTextStyle(AppText.title28Italic),
        'Plus Jakarta Sans SemiBold Italic · 28 px · line 36 · tracking -0.5',
      );
    });
  });

  testWidgets('the page lists every text style and every color', (
    tester,
  ) async {
    // A phone-sized window.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const StyleGuidePage()),
    );

    // Every text style: the example, its Dart name, its numbers, its Figma name.
    for (final entry in AppText.all) {
      final why = entry.dartName;
      // The example of the label style is "MUSIC ROOM". The 3 top bars of the
      // Top bar section write it too, so there are 4 in all.
      final expected = entry.example == 'SALA DE MUSICA' ? 4 : 1;
      expect(find.text(entry.example), findsNWidgets(expected), reason: why);
      expect(
        find.text('AppText.${entry.dartName}'),
        findsOneWidget,
        reason: why,
      );
      expect(
        find.text(describeTextStyle(entry.style)),
        findsOneWidget,
        reason: why,
      );
      expect(
        find.text('Figma: ${entry.figmaName}'),
        findsOneWidget,
        reason: why,
      );
    }

    // Every color: its Figma name and its value.
    for (final entry in AppColors.all) {
      expect(find.text(entry.name), findsOneWidget, reason: entry.name);
    }
    expect(
      find.text('#64ABB6'),
      findsNWidgets(2),
    ); // action/primary, accent/cyan

    // A layout that does not fit would have thrown an error during the test.
    expect(tester.takeException(), isNull);
  });

  testWidgets('the page shows every button, the 4 states of the main ones', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const StyleGuidePage()),
    );

    // The title, and the label of every button of the design.
    expect(find.text('Buttons'), findsOneWidget);
    for (final label in [
      'Create account',
      'Invite a friend',
      'Accept',
      'Reject',
      'Follow',
      'Log out',
      'Change server address',
      'Google',
      'OR CONNECT WITH',
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }

    // 5 buttons are shown in the 4 states (normal, pressed, disabled, loading):
    // Primary large and small, Secondary chip and danger, Google.
    for (final state in ['normal', 'pressed', 'disabled', 'loading']) {
      expect(find.text(state), findsNWidgets(5), reason: state);
    }
    // Each of them has a loading sample with a spinner. (The mini player that is
    // being fetched, lower on the page, has one more.)
    expect(find.byType(CircularProgressIndicator), findsNWidgets(5 + 1));

    expect(tester.takeException(), isNull);
  });

  testWidgets('the page shows the pills and the two looks of the Linked '
      'accounts card', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const StyleGuidePage()),
    );

    expect(find.text('StatusPill.success'), findsOneWidget);
    expect(find.byType(StatusPill), findsNWidgets(4)); // 3 samples + Linked
    // Google linked: the pill and the email. Google not linked: the button.
    final cards = find.byType(LinkedAccountsCard, skipOffstage: false);
    expect(cards, findsNWidgets(2));
    Finder inCards(String text) => find.descendant(
      of: cards,
      matching: find.text(text, skipOffstage: false),
    );
    expect(inCards('maya@studio.cc'), findsOneWidget);
    expect(inCards('Link'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the page shows the text field in all its states', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const StyleGuidePage()),
    );

    expect(find.text('Text fields'), findsOneWidget);
    // 9 samples: hint, text, focused, error, 3 passwords, an action, disabled.
    expect(find.byType(AppTextField), findsNWidgets(9));
    expect(find.text('At least 8 characters'), findsOneWidget);
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('The passwords are not the same.'), findsOneWidget);

    // 3 of them are passwords, so 3 eyes.
    final eyes = find.descendant(
      of: find.byType(AppTextField),
      matching: find.byType(SvgPicture),
    );
    expect(eyes, findsNWidgets(3));

    // The lines inside the boxes: 1 cyan (the focused sample, with no cursor)
    // and 2 in the error color.
    Color? lineOf(DecoratedBox box) {
      final decoration = box.decoration;
      return decoration is BoxDecoration
          ? (decoration.border as Border?)?.top.color
          : null;
    }

    final lines = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(AppTextField),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map(lineOf)
        .whereType<Color>()
        .toList();
    expect(lines.where((c) => c == AppColors.actionPrimary), hasLength(1));
    expect(lines.where((c) => c == AppColors.textError), hasLength(2));

    expect(tester.takeException(), isNull);
  });

  testWidgets('the page shows the top bar and the 4 kinds of banner', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const StyleGuidePage()),
    );

    expect(find.text('Top bar and banners'), findsOneWidget);

    // 3 top bars: with the 2 buttons, with the back button only, and a title
    // that is too long.
    expect(find.byType(AppTopBar), findsNWidgets(3));
    // 3 bars, plus the example of the label style.
    expect(find.text('SALA DE MUSICA'), findsNWidgets(4));
    expect(find.byType(TopBarProfileButton), findsNWidgets(2));

    // 5 banners: the 4 kinds, and a long message.
    expect(find.byType(AppBanner), findsNWidgets(5));
    final kinds = tester
        .widgetList<AppBanner>(find.byType(AppBanner))
        .map((banner) => banner.kind)
        .toSet();
    expect(kinds, AppBannerKind.values.toSet());
    expect(find.text('Verify now'), findsOneWidget);

    // The title that is too long ends with "…".
    final paragraph = tester.renderObject<RenderParagraph>(
      find.text('A page with a very very long title'),
    );
    expect(paragraph.didExceedMaxLines, isTrue);

    expect(tester.takeException(), isNull);
  });

  testWidgets('the page shows the mini player card in 4 looks', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const StyleGuidePage()),
    );

    expect(find.text('Mini player'), findsOneWidget);
    final cards = tester
        .widgetList<MiniPlayer>(find.byType(MiniPlayer))
        .toList();
    expect(cards, hasLength(4));
    // Playing (the Figma numbers), paused, being fetched, and a long title.
    expect(
      [for (final card in cards) card.isPlaying],
      [true, false, false, true],
    );
    expect(
      [for (final card in cards) card.isPreparing],
      [false, false, true, false],
    );
    expect(cards.first.progress, 0.42);
    expect(cards.first.title, 'Sunset Flight');
    expect(cards.first.artist, 'Arlo Parks & Ezra');
    for (final card in tester.widgetList(find.byType(MiniPlayer))) {
      expect(tester.getSize(find.byWidget(card)), const Size(350, 64));
    }

    // A long title and a long artist end with "…" and do not break the card.
    final paragraph = tester.renderObject<RenderParagraph>(
      find.text('Harder, Better, Faster, Stronger (Alive 2007 Remastered)'),
    );
    expect(paragraph.didExceedMaxLines, isTrue);
    expect(tester.takeException(), isNull);
  });
}
