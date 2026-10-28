import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/devices/delegate_row.dart';
import 'package:app/features/devices/devices_buttons.dart';
import 'package:app/features/devices/devices_intro.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The small parts of the devices page (mini phase 7.3): the row of a friend, the
// buttons, the introduction, the heading and the note. The numbers come from the Figma
// frame `1:2360`.

/// Draws [child] [width] wide at the top left of the screen.
Widget _box(Widget child, {double width = 318}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: width, child: child),
      ),
    ),
  );
}

/// Draws [child] as small as it wants, at the top left.
Widget _loose(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(alignment: Alignment.topLeft, child: child),
    ),
  );
}

void _rect(WidgetTester tester, Finder finder, Rect rect) {
  final actual = tester.getRect(finder);
  expect(actual.left, closeTo(rect.left, 0.01), reason: 'left');
  expect(actual.top, closeTo(rect.top, 0.01), reason: 'top');
  expect(actual.width, closeTo(rect.width, 0.01), reason: 'width');
  expect(actual.height, closeTo(rect.height, 0.01), reason: 'height');
}

void _at(WidgetTester tester, Finder finder, double x, double y) {
  final topLeft = tester.getTopLeft(finder);
  expect(topLeft.dx, closeTo(x, 0.01), reason: 'x');
  expect(topLeft.dy, closeTo(y, 0.01), reason: 'y');
}

/// The width of the text [text] as it is drawn.
double _textWidth(WidgetTester tester, String text) {
  return tester.getSize(find.text(text)).width;
}

/// A box that holds a word is as wide as its parts, and about as wide as Figma (the
/// fonts of Figma draw the words a little wider or narrower).
void _width(WidgetTester tester, Finder finder, double parts, double figma) {
  final width = tester.getSize(finder).width;
  expect(width, closeTo(parts, 0.01), reason: 'its parts');
  expect(width, closeTo(figma, 1.5), reason: 'Figma');
}

/// The box (color, corners, shadow) of the button [finder].
BoxDecoration _buttonBox(WidgetTester tester, Finder finder) {
  final box = tester.widget<DecoratedBox>(
    find.descendant(of: finder, matching: find.byType(DecoratedBox)).first,
  );
  return box.decoration as BoxDecoration;
}

double _opacity(WidgetTester tester, Finder finder) {
  return tester
      .widget<Opacity>(
        find.descendant(of: finder, matching: find.byType(Opacity)).first,
      )
      .opacity;
}

void main() {
  setUpAll(loadAppFonts);

  group('the row of a friend (Figma 1:2405)', () {
    DelegateRow row({VoidCallback? onRevoke, String scope = 'Full playback'}) {
      return DelegateRow(
        name: 'Sara Chen',
        scopeText: scope,
        picture: const AssetImage('assets/images/devices_delegate_sample.jpg'),
        onRevoke: onRevoke,
      );
    }

    testWidgets('is 318 x 50 in the color of the text fields', (tester) async {
      await tester.pumpWidget(_box(row(onRevoke: () {})));

      _rect(
        tester,
        find.byType(DelegateRow),
        const Rect.fromLTWH(0, 0, 318, 50),
      );
      final card =
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: find.byType(DelegateRow),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(card.color, AppColors.surfaceTextField);
      expect(card.borderRadius, BorderRadius.circular(8));
      final picture = decorationAround(tester, find.byType(AppAvatar));
      expect(picture.boxShadow, AppShadows.subtle);
      expect(picture.shape, BoxShape.circle);
    });

    testWidgets('the picture, the two lines and Revoke at their places', (
      tester,
    ) async {
      await tester.pumpWidget(_box(row(onRevoke: () {})));

      _rect(tester, find.byType(AppAvatar), const Rect.fromLTWH(8, 9, 32, 32));
      expect(tester.widget<AppAvatar>(find.byType(AppAvatar)).size, 32);
      expect(
        tester.widget<AppAvatar>(find.byType(AppAvatar)).image,
        const AssetImage('assets/images/devices_delegate_sample.jpg'),
      );
      _at(tester, find.text('Sara Chen (Delegated)'), 48, 8);
      expect(tester.getSize(find.text('Sara Chen (Delegated)')).height, 16);
      _at(tester, find.text('Full playback'), 48, 24);
      expect(tester.getSize(find.text('Full playback')).height, 18);
      final revoke = tester.getRect(find.byType(RevokeButton));
      expect(revoke.right, closeTo(310, 0.01));
      expect(revoke.top, closeTo(11, 0.01));
      expect(revoke.height, closeTo(28, 0.01));
      // The texts take the room that is left, 8 before Revoke.
      final texts = find
          .ancestor(
            of: find.text('Full playback'),
            matching: find.byType(Column),
          )
          .first;
      expect(tester.getRect(texts).left, closeTo(48, 0.01));
      expect(tester.getRect(texts).right, closeTo(revoke.left - 8, 0.01));
    });

    testWidgets('the name is light and (Delegated) is light cyan', (
      tester,
    ) async {
      await tester.pumpWidget(_box(row(onRevoke: () {})));

      final text = tester.widget<RichText>(
        find.descendant(
          of: find.byType(DelegateRow),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is RichText &&
                widget.text.toPlainText() == 'Sara Chen (Delegated)',
          ),
        ),
      );
      final span = text.text as TextSpan;
      expect(span.style!.color, AppColors.textPrimary);
      expect(span.style!.fontWeight, FontWeight.w500);
      expect(span.style!.fontSize, 12);
      expect(span.style!.height, 16 / 12);
      expect(span.style!.letterSpacing, 0.24);
      final parts = (span.children!.single as TextSpan).children!;
      expect((parts[0] as TextSpan).text, 'Sara Chen ');
      expect((parts[1] as TextSpan).text, '(Delegated)');
      expect((parts[1] as TextSpan).style!.color, AppColors.textWarning);
      final scope = styleOf(tester, 'Full playback');
      expect(scope.color, AppColors.textSoft);
      expect(scope.fontWeight, FontWeight.w400);
      expect(scope.fontSize, 12);
      expect(scope.height, 18 / 12);
      expect(scope.letterSpacing, 0.12);
    });

    testWidgets('long texts end with … and leave the room of Revoke', (
      tester,
    ) async {
      const scopeText = 'Full playback + song choice, and much more than that';
      await tester.pumpWidget(
        _box(
          DelegateRow(
            name: 'Somebody with a very very long name indeed',
            scopeText: scopeText,
            onRevoke: () {},
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final scope = tester.widget<Text>(find.text(scopeText));
      expect(scope.maxLines, 1);
      expect(scope.overflow, TextOverflow.ellipsis);
      final revokeLeft = tester.getRect(find.byType(RevokeButton)).left;
      expect(
        tester.getRect(find.text(scopeText)).right,
        lessThanOrEqualTo(revokeLeft - 8 + 0.01),
      );
      final name = tester.widget<RichText>(
        find
            .descendant(
              of: find.byType(DelegateRow),
              matching: find.byType(RichText),
            )
            .first,
      );
      expect(name.maxLines, 1);
      expect(name.overflow, TextOverflow.ellipsis);
      // No picture: a person on a dark disc.
      expect(tester.widget<AppAvatar>(find.byType(AppAvatar)).image, isNull);
    });

    testWidgets('Revoke calls back, and is pale without a callback', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(_box(row(onRevoke: () => taps++)));
      await tester.tap(find.byType(RevokeButton));
      expect(taps, 1);
      expect(_opacity(tester, find.byType(RevokeButton)), 1);

      await tester.pumpWidget(_box(row()));
      expect(_opacity(tester, find.byType(RevokeButton)), 0.4);
    });
  });

  group('the buttons', () {
    testWidgets('Rescan: 16 high, the arrow then the cyan word', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(_loose(RescanButton(onPressed: () => taps++)));

      expect(tester.getSize(find.byType(RescanButton)).height, 16);
      _width(
        tester,
        find.byType(RescanButton),
        10.6667 + 4 + _textWidth(tester, 'Rescan'),
        58.67,
      );
      _rect(
        tester,
        iconNamed('refresh_11.svg'),
        const Rect.fromLTWH(0, 2.67, 10.67, 10.67),
      );
      _at(tester, find.text('Rescan'), 14.67, 0);
      final word = styleOf(tester, 'Rescan');
      expect(word.color, AppColors.actionPrimary);
      expect(word.fontWeight, FontWeight.w500);
      expect(word.fontSize, 12);
      expect(word.height, 16 / 12);
      expect(word.letterSpacing, 0.24);
      final rescanBox = _buttonBox(tester, find.byType(RescanButton));
      expect(rescanBox.color, isNull);
      expect(rescanBox.borderRadius, BorderRadius.circular(4));
      await tester.tap(find.byType(RescanButton));
      expect(taps, 1);
    });

    testWidgets('Revoke: 28 high, raised, corners of 8, a light lift', (
      tester,
    ) async {
      await tester.pumpWidget(
        _loose(RevokeButton(friendName: 'Sara Chen', onPressed: () {})),
      );

      expect(tester.getSize(find.byType(RevokeButton)).height, 28);
      _width(
        tester,
        find.byType(RevokeButton),
        12 + 10.5 + 4 + _textWidth(tester, 'Revoke') + 12,
        81.5,
      );
      final box = _buttonBox(tester, find.byType(RevokeButton));
      expect(box.color, AppColors.surfaceRaised);
      expect(box.borderRadius, BorderRadius.circular(8));
      expect(box.boxShadow, AppShadows.buttonLift);
      _rect(
        tester,
        iconNamed('revoke_11.svg'),
        const Rect.fromLTWH(12, 8.46, 10.5, 11.08),
      );
      _at(tester, find.text('Revoke'), 26.5, 6);
      final word = styleOf(tester, 'Revoke');
      expect(word.color, AppColors.textPrimary);
      expect(word.fontWeight, FontWeight.w500);
      expect(word.letterSpacing, 0.24);
    });

    testWidgets('Delegate Control: 36 high, cyan, a floating shadow', (
      tester,
    ) async {
      await tester.pumpWidget(_loose(DelegateControlButton(onPressed: () {})));

      expect(tester.getSize(find.byType(DelegateControlButton)).height, 36);
      _width(
        tester,
        find.byType(DelegateControlButton),
        16 + 14.6667 + 6 + _textWidth(tester, 'Delegate Control') + 16,
        169.67,
      );
      final box = _buttonBox(tester, find.byType(DelegateControlButton));
      expect(box.color, AppColors.actionPrimary);
      expect(box.borderRadius, BorderRadius.circular(8));
      expect(box.boxShadow, AppShadows.floating);
      _rect(
        tester,
        iconNamed('person_add_15.svg'),
        const Rect.fromLTWH(16, 12.67, 14.67, 10.67),
      );
      _at(tester, find.text('Delegate Control'), 36.67, 8);
      final word = styleOf(tester, 'Delegate Control');
      expect(word.color, AppColors.textOnPrimary);
      expect(word.fontWeight, FontWeight.w600);
      expect(word.fontSize, 14);
      expect(word.height, 20 / 14);
      expect(word.letterSpacing, 0.14);
    });

    testWidgets('the round button: 37.7 x 40, the chip color, a power sign', (
      tester,
    ) async {
      await tester.pumpWidget(
        _loose(RemoveDeviceButton(deviceName: 'iPad', onPressed: () {})),
      );

      _rect(
        tester,
        find.byType(RemoveDeviceButton),
        const Rect.fromLTWH(0, 0, 37.67, 40),
      );
      final box = _buttonBox(tester, find.byType(RemoveDeviceButton));
      expect(box.color, AppColors.surfaceChip);
      expect(box.borderRadius, BorderRadius.circular(999));
      final power = tester.getRect(iconNamed('power_17.svg'));
      expect(power.width, closeTo(16.67, 0.01));
      expect(power.height, closeTo(16.67, 0.01));
      expect(power.center.dx, closeTo(37.67 / 2, 0.01));
      expect(power.center.dy, closeTo(20, 0.01));
    });

    testWidgets('a screen reader hears one button with its name, and taps it', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        _loose(
          Column(
            children: [
              RescanButton(onPressed: () => taps++),
              RevokeButton(friendName: 'Sara Chen', onPressed: () => taps++),
              DelegateControlButton(onPressed: () => taps++),
              RemoveDeviceButton(deviceName: 'iPad', onPressed: () => taps++),
            ],
          ),
        ),
      );

      for (final (finder, label) in [
        (find.byType(RescanButton), 'Rescan'),
        (find.byType(RevokeButton), 'Revoke Sara Chen'),
        (find.byType(DelegateControlButton), 'Delegate Control'),
        (find.byType(RemoveDeviceButton), 'Remove iPad'),
      ]) {
        expect(
          tester.getSemantics(finder),
          matchesSemantics(
            label: label,
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        tester.semantics.tap(find.semantics.byLabel(label));
      }
      expect(taps, 4);
      semantics.dispose();
    });

    testWidgets('under a part that has its own words, each button keeps only '
        'its name', (tester) async {
      final semantics = tester.ensureSemantics();
      // A part with words over one button alone: without a group of its own, the
      // button would take these words too.
      Widget under(Widget button) => Semantics(label: 'A card', child: button);
      await tester.pumpWidget(
        _loose(
          Column(
            children: [
              under(RescanButton(onPressed: () {})),
              under(RevokeButton(friendName: 'Sara Chen', onPressed: () {})),
              under(DelegateControlButton(onPressed: () {})),
              under(RemoveDeviceButton(deviceName: 'iPad', onPressed: () {})),
            ],
          ),
        ),
      );

      for (final (finder, label) in [
        (find.byType(RescanButton), 'Rescan'),
        (find.byType(RevokeButton), 'Revoke Sara Chen'),
        (find.byType(DelegateControlButton), 'Delegate Control'),
        (find.byType(RemoveDeviceButton), 'Remove iPad'),
      ]) {
        expect(tester.getSemantics(finder).label, label);
      }
      semantics.dispose();
    });

    testWidgets('without a callback a button is pale and disabled', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _loose(const DelegateControlButton(onPressed: null)),
      );

      expect(_opacity(tester, find.byType(DelegateControlButton)), 0.4);
      expect(
        tester.getSemantics(find.byType(DelegateControlButton)),
        matchesSemantics(
          label: 'Delegate Control',
          isButton: true,
          hasEnabledState: true,
        ),
      );
      semantics.dispose();
    });
  });

  group('the introduction (Figma 1:2363)', () {
    testWidgets('is 132 high: the label, the title and the sentence', (
      tester,
    ) async {
      await tester.pumpWidget(_box(const DevicesIntro(), width: 390));

      _rect(
        tester,
        find.byType(DevicesIntro),
        const Rect.fromLTWH(0, 0, 390, 132),
      );
      // 20 at each side: the parts are 350 wide.
      expect(
        tester
            .getRect(
              find
                  .descendant(
                    of: find.byType(DevicesIntro),
                    matching: find.byType(Column),
                  )
                  .first,
            )
            .width,
        350,
      );
      final badge = find
          .ancestor(
            of: iconNamed('cast_12.svg'),
            matching: find.byType(Container),
          )
          .first;
      _rect(tester, badge, const Rect.fromLTWH(20, 16, 20, 20));
      final round = tester.widget<Container>(badge).decoration as BoxDecoration;
      expect(round.color, AppColors.surfaceSuccessDeep);
      expect(round.shape, BoxShape.circle);
      _rect(
        tester,
        iconNamed('cast_12.svg'),
        const Rect.fromLTWH(24.17, 21.33, 11.67, 9.33),
      );
      _at(tester, find.text('SPATIAL AUDIO MESH'), 44, 18);
      final label = styleOf(tester, 'SPATIAL AUDIO MESH');
      expect(label.color, AppColors.statusSuccess);
      expect(label.fontWeight, FontWeight.w500);
      expect(label.fontSize, 12);
      expect(label.letterSpacing, 0.6);

      _at(tester, find.text('Delegated Music Control'), 20, 40);
      expect(tester.getSize(find.text('Delegated Music Control')).height, 36);
      final title = styleOf(tester, 'Delegated Music Control');
      expect(title.fontFamily, 'Plus Jakarta Sans');
      expect(title.fontWeight, FontWeight.w700);
      expect(title.fontSize, 28);
      expect(title.height, 36 / 28);
      expect(title.letterSpacing, -0.42);
      expect(title.color, AppColors.textPrimary);

      const sentence =
          'Share playback authority with friends without handing over your '
          'phone.';
      _at(tester, find.text(sentence), 20, 80);
      // Two lines of 22, like Figma.
      expect(tester.getSize(find.text(sentence)).height, 44);
      final style = styleOf(tester, sentence);
      expect(style.color, AppColors.textSoft);
      expect(style.fontSize, 14);
      expect(style.height, 22 / 14);
    });

    testWidgets('a screen reader hears the title as a heading', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_box(const DevicesIntro(), width: 390));

      expect(
        tester.getSemantics(find.text('Delegated Music Control')),
        matchesSemantics(label: 'Delegated Music Control', isHeader: true),
      );
      semantics.dispose();
    });
  });

  group('the heading of the devices (Figma 1:2375)', () {
    testWidgets('the title, the number in its pill, Rescan on the right', (
      tester,
    ) async {
      var rescans = 0;
      await tester.pumpWidget(
        _box(DevicesHeading(count: 3, onRescan: () => rescans++), width: 350),
      );

      _rect(
        tester,
        find.byType(DevicesHeading),
        const Rect.fromLTWH(0, 0, 350, 20),
      );
      _at(tester, find.text('Active Sound Systems'), 0, 0);
      final title = styleOf(tester, 'Active Sound Systems');
      expect(title.fontWeight, FontWeight.w600);
      expect(title.fontSize, 14);
      expect(title.height, 20 / 14);
      expect(title.letterSpacing, 0.14);
      expect(title.color, AppColors.textPrimary);
      final pill = find
          .ancestor(of: find.text('3'), matching: find.byType(DecoratedBox))
          .first;
      _at(
        tester,
        pill,
        tester.getRect(find.text('Active Sound Systems')).right + 4,
        0,
      );
      expect(tester.getSize(pill).height, 20);
      _width(tester, pill, 8 + _textWidth(tester, '3') + 8, 24);
      final box = tester.widget<DecoratedBox>(pill).decoration as BoxDecoration;
      expect(box.color, AppColors.surfaceCard);
      expect(box.borderRadius, BorderRadius.circular(999));
      expect(styleOf(tester, '3').color, AppColors.textSoft);
      expect(tester.getRect(find.text('3')).top, closeTo(2, 0.01));
      expect(styleOf(tester, '3').letterSpacing, 0.24);
      final rescan = tester.getRect(find.byType(RescanButton));
      expect(rescan.right, closeTo(350, 0.01));
      expect(rescan.top, closeTo(2, 0.01));
      expect(rescan.height, closeTo(16, 0.01));
      await tester.tap(find.byType(RescanButton));
      expect(rescans, 1);
    });

    testWidgets('no number while it is not known, and a screen reader hears '
        'how many devices', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _box(DevicesHeading(count: null, onRescan: () {}), width: 350),
      );
      expect(find.text('3'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(DevicesHeading),
          matching: find.byType(DecoratedBox),
        ),
        findsOneWidget,
        reason: 'only the box of Rescan',
      );

      await tester.pumpWidget(
        _box(DevicesHeading(count: 1, onRescan: () {}), width: 350),
      );
      expect(find.bySemanticsLabel('1 device'), findsOneWidget);
      await tester.pumpWidget(
        _box(DevicesHeading(count: 3, onRescan: () {}), width: 350),
      );
      expect(find.bySemanticsLabel('3 devices'), findsOneWidget);
      expect(
        tester.getSemantics(find.text('Active Sound Systems')),
        matchesSemantics(label: 'Active Sound Systems', isHeader: true),
      );
      semantics.dispose();
    });
  });

  group('the note at the end (Figma 1:2468)', () {
    testWidgets('the shield in its round, the title and the three lines', (
      tester,
    ) async {
      await tester.pumpWidget(_box(const DevicesSafetyNote(), width: 390));

      _rect(
        tester,
        find.byType(DevicesSafetyNote),
        const Rect.fromLTWH(0, 0, 390, 146),
      );
      final round = find
          .ancestor(
            of: iconNamed('shield_heart_17.svg'),
            matching: find.byType(Container),
          )
          .first;
      _rect(tester, round, const Rect.fromLTWH(177, 24, 36, 36));
      final box = tester.widget<Container>(round).decoration as BoxDecoration;
      expect(box.color, AppColors.surfaceCard);
      expect(box.shape, BoxShape.circle);
      expect(box.boxShadow, AppShadows.buttonLift);
      _rect(
        tester,
        iconNamed('shield_heart_17.svg'),
        const Rect.fromLTWH(188.33, 33.67, 13.33, 16.67),
      );
      final title = tester.getRect(find.text('Protected Session Delegation'));
      expect(title.top, closeTo(68, 0.01));
      expect(title.height, closeTo(20, 0.01));
      expect(title.center.dx, closeTo(195, 0.01));
      final titleStyle = styleOf(tester, 'Protected Session Delegation');
      expect(titleStyle.fontWeight, FontWeight.w600);
      expect(titleStyle.letterSpacing, 0.14);
      const lines =
          'You can revoke access instantly at any moment.\n'
          'Handing over playback control never exposes\n'
          'passwords, private libraries, or linked credentials.';
      final text = tester.getRect(find.text(lines));
      expect(text.top, closeTo(92, 0.01));
      expect(text.height, closeTo(54, 0.01));
      expect(text.center.dx, closeTo(195, 0.01));
      expect(text.width, lessThanOrEqualTo(320));
      final style = styleOf(tester, lines);
      expect(style.color, AppColors.textSoft);
      expect(style.fontSize, 12);
      expect(style.letterSpacing, 0.12);
      expect(tester.widget<Text>(find.text(lines)).textAlign, TextAlign.center);
    });
  });
}
