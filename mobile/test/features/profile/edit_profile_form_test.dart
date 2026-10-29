import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/data/my_profile.dart';
import 'package:app/features/profile/edit_layer_card.dart';
import 'package:app/features/profile/edit_profile_form.dart';
import 'package:app/features/profile/genre_editor.dart';
import 'package:app/features/profile/photo_field.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/dashed_button.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The look of the Edit profile page (mini phase 2.9). The numbers come from the
// Figma frame "Music Room — Edit profile" (`17:48887`), 390 wide. The profile
// below has the texts and the 3 genres of that frame, so the page has the heights
// of Figma (the cards are 536, 262 and 262 high). What the buttons do (2.10) is
// in `edit_profile_save_test.dart`.

const _bio =
    'Sound designer & selector based in Brooklyn. Curating late night vinyl & '
    'democratic listening sessions.';

MyProfile _profile({
  String? avatarUrl,
  String publicBio = _bio,
  List<String> genres = const ['Soul', 'Neo-Psychedelia', 'Japanese City Pop'],
}) {
  return MyProfile(
    id: 'u1',
    email: 'maya@studio.cc',
    displayName: 'Maya Lin',
    avatarUrl: avatarUrl,
    publicBio: publicBio,
    friendsOnlyBio:
        'Always up for a vinyl swap and a late-night listening session.',
    privateNotes:
        'Dig for more Japanese city pop on the next record-store trip.',
    musicPreferences: genres,
  );
}

/// Opens the form in a tall window (so that everything is on the screen). A save
/// is a call that finishes at once (the look does not need more).
Future<void> _open(
  WidgetTester tester, {
  MyProfile? profile,
  double height = 1900,
}) async {
  tester.view.physicalSize = Size(390, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: SafeArea(
          child: EditProfileForm(
            profile: profile ?? _profile(),
            onSave: (changes) async {},
          ),
        ),
      ),
    ),
  );
}

Finder get _fields => find.byType(AppTextField);

/// The small cameras: one in the field Profile photo, and one on the ring when the photo can
/// be changed.
Finder get _cameras => find.byWidgetPredicate((widget) {
  if (widget is! SvgPicture) return false;
  final loader = widget.bytesLoader;
  return loader is SvgAssetLoader && loader.assetName.endsWith('camera_20.svg');
});

Rect _field(WidgetTester tester, int index) =>
    tester.getRect(_fields.at(index));

String _textOf(WidgetTester tester, int index) {
  return tester
      .widget<TextField>(
        find.descendant(
          of: _fields.at(index),
          matching: find.byType(TextField),
        ),
      )
      .controller!
      .text;
}

void main() {
  setUpAll(loadAppFonts);

  group('the top', () {
    testWidgets('the top bar is 64 high: back arrow, the title, and Save on '
        'the right', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(AppTopBar)),
        const Rect.fromLTWH(0, 0, 390, 64),
      );
      expect(find.text('Edit profile'), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);
      expect(
        tester.getRect(find.byType(TopBarTextAction)),
        const Rect.fromLTWH(326, 10, 44, 44),
      );
      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets(
      'the photo: a ring of 104 (cyan at 10%) in the middle, 24 under '
      'the bar, with the picture of 96 inside',
      (tester) async {
        await _open(tester);

        final avatar = tester.getRect(find.byType(AppAvatar));
        expect(avatar, const Rect.fromLTWH(147, 92, 96, 96));
        final ring = tester.getRect(
          find
              .ancestor(
                of: find.byType(AppAvatar),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        expect(ring, const Rect.fromLTWH(143, 88, 104, 104));
        final decoration =
            tester
                    .widget<DecoratedBox>(
                      find
                          .ancestor(
                            of: find.byType(AppAvatar),
                            matching: find.byType(DecoratedBox),
                          )
                          .first,
                    )
                    .decoration
                as BoxDecoration;
        expect(decoration.shape, BoxShape.circle);
        expect(decoration.color, AppColors.surfaceTealTint);
      },
    );

    testWidgets(
      'a form that cannot pick a photo: the ring has no camera and the '
      'field is pale',
      (tester) async {
        await _open(tester);

        expect(find.bySemanticsLabel('Change profile photo'), findsNothing);
        // The only camera is the small one in the field Profile photo.
        expect(_cameras, findsOneWidget);
        expect(
          tester
              .widget<Opacity>(
                find.descendant(
                  of: find.byType(PhotoField),
                  matching: find.byType(Opacity),
                ),
              )
              .opacity,
          0.4,
        );
      },
    );

    testWidgets(
      'a form that can pick a photo: the camera is on the lower right '
      'of the ring (36, 4 out of it), and the ring keeps its place',
      (tester) async {
        tester.view.physicalSize = const Size(390, 1900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: SafeArea(
                child: EditProfileForm(
                  profile: _profile(),
                  onSave: (changes) async {},
                  pickPhoto: (source) async => null,
                  onUploadPhoto: (photo) async {},
                  onRemovePhoto: () async {},
                ),
              ),
            ),
          ),
        );

        expect(_cameras, findsNWidgets(2));
        // The ring is at (143, 88) and is 104 wide: its lower right corner is (247, 192). The
        // round of 36 goes 4 out of it (215..251, 160..196), and the camera of 16 is in its
        // middle.
        expect(
          tester.getRect(_cameras.first),
          const Rect.fromLTWH(225, 170, 16, 16),
        );
        expect(
          tester.getRect(find.byType(AppAvatar)),
          const Rect.fromLTWH(147, 92, 96, 96),
        );
        expect(
          tester.getRect(find.byType(PhotoField)),
          const Rect.fromLTWH(20, 216, 350, 72),
        );
        final handle = tester.ensureSemantics();
        expect(
          tester.getSemantics(find.bySemanticsLabel('Change profile photo')),
          matchesSemantics(
            label: 'Change profile photo',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      },
    );

    testWidgets('the picture of the user is the one in the ring (an address '
        'gives a network picture, none gives the person)', (tester) async {
      await _open(
        tester,
        profile: _profile(avatarUrl: 'https://x.test/me.png'),
      );
      expect(
        (tester.widget<AppAvatar>(find.byType(AppAvatar)).image!
                as NetworkImage)
            .url,
        'https://x.test/me.png',
      );

      await _open(tester);
      expect(tester.widget<AppAvatar>(find.byType(AppAvatar)).image, isNull);
    });
  });

  group('the fields about the person', () {
    testWidgets(
      'Profile photo, Display name and Email: 18 apart, 72, 72 and 96 '
      'high, from y 216',
      (tester) async {
        await _open(tester);

        // 64 + 24 + 104 + 24 = 216. The photo is a field of 72 like the others (it took
        // the place of the field Avatar link), but it is a button.
        expect(
          tester.getRect(find.byType(PhotoField)),
          const Rect.fromLTWH(20, 216, 350, 72),
        );
        expect(_field(tester, 0), const Rect.fromLTWH(20, 306, 350, 72));
        expect(_field(tester, 1), const Rect.fromLTWH(20, 396, 350, 96));
        expect(find.text('Profile photo'), findsOneWidget);
        expect(find.text('Display name'), findsOneWidget);
        expect(find.text('Email'), findsOneWidget);
        expect(find.text('Avatar link'), findsNothing);
      },
    );

    testWidgets('they start with what the user has now: the name, and the '
        'email', (tester) async {
      await _open(tester);

      expect(_textOf(tester, 0), 'Maya Lin');
      expect(_textOf(tester, 1), 'maya@studio.cc');
    });

    testWidgets('the email is locked: a lock, the text that cannot change, and '
        '"You cannot change your email."', (tester) async {
      await _open(tester);

      final email = tester.widget<AppTextField>(_fields.at(1));
      expect(email.isLocked, isTrue);
      expect(email.helperText, 'You cannot change your email.');
      expect(find.text('You cannot change your email.'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: _fields.at(1),
                matching: find.byType(TextField),
              ),
            )
            .readOnly,
        isTrue,
      );
    });

    testWidgets('the name can be typed', (tester) async {
      await _open(tester);

      await tester.enterText(
        find.descendant(of: _fields.at(0), matching: find.byType(TextField)),
        'Maya L.',
      );

      expect(_textOf(tester, 0), 'Maya L.');
    });
  });

  group('the title of the layers', () {
    testWidgets(
      'a cyan label (tracking 0.8) and a title, 24 under the fields',
      (tester) async {
        await _open(tester);

        // 396 + 96 + 24 = 516.
        final label = tester.getRect(find.text('PRIVACY ARCHITECTURE'));
        expect(label.topLeft, const Offset(20, 516));
        expect(label.height, 18);
        final title = tester.getRect(find.text('Information access layers'));
        expect(title.topLeft, const Offset(20, 538));
        expect(title.height, 22);
        final labelStyle = tester
            .widget<Text>(find.text('PRIVACY ARCHITECTURE'))
            .style!;
        expect(labelStyle.fontSize, 12);
        expect(labelStyle.fontWeight, FontWeight.w500);
        expect(labelStyle.height, closeTo(18 / 12, 0.001));
        expect(labelStyle.letterSpacing, 0.8);
        expect(labelStyle.color, AppColors.accentCyan);
        final titleStyle = tester
            .widget<Text>(find.text('Information access layers'))
            .style!;
        expect(titleStyle.fontSize, 14);
        expect(titleStyle.fontWeight, FontWeight.w500);
        expect(titleStyle.color, AppColors.textPrimary);
      },
    );
  });

  group('the 3 cards', () {
    testWidgets('are 350 wide, 24 apart: 536, 262 and 262 high (like Figma)', (
      tester,
    ) async {
      await _open(tester);

      final cards = find.byType(EditLayerCard);
      expect(cards, findsNWidgets(3));
      // 516 + 44 + 24 = 584.
      expect(
        tester.getRect(cards.at(0)),
        const Rect.fromLTWH(20, 584, 350, 536),
      );
      expect(
        tester.getRect(cards.at(1)),
        const Rect.fromLTWH(20, 1144, 350, 262),
      );
      expect(
        tester.getRect(cards.at(2)),
        const Rect.fromLTWH(20, 1430, 350, 262),
      );
    });

    testWidgets('have the card color, round corners of 12 and the shadow of '
        'the cards', (tester) async {
      await _open(tester);

      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(EditLayerCard).first,
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.boxShadow, AppShadows.card);
    });

    testWidgets('each heading: the icon of 20 (green, cyan, light cyan), the '
        'pill, and the title of 18 28 under them', (tester) async {
      await _open(tester);

      final expectations = [
        (
          'Everyone',
          'Public information',
          'globe_20.svg',
          AppColors.statusSuccess,
          600.0,
        ),
        (
          'Friends only',
          'Friends-only circle',
          'users_20.svg',
          AppColors.accentCyan,
          1160.0,
        ),
        (
          'Only you',
          'Private vault',
          'shield_check_20.svg',
          AppColors.statusWarning,
          1446.0,
        ),
      ];
      for (final (pill, title, icon, color, top) in expectations) {
        expect(find.text(pill), findsOneWidget, reason: pill);
        final titleBox = tester.getRect(find.text(title));
        expect(titleBox.topLeft, Offset(36, top + 34), reason: title);
        expect(titleBox.height, 28, reason: title);
        final style = tester.widget<Text>(find.text(title)).style!;
        expect(style.fontFamily, AppText.titleFont, reason: title);
        expect(style.fontSize, 18, reason: title);
        expect(style.letterSpacing, -0.5, reason: title);

        final iconWidget = tester
            .widgetList<SvgPicture>(find.byType(SvgPicture))
            .firstWhere((svg) => svg.bytesLoader.toString().contains(icon));
        expect(
          iconWidget.colorFilter,
          ColorFilter.mode(color, BlendMode.srcIn),
        );
        final iconBox = tester.getRect(find.byWidget(iconWidget));
        expect(iconBox, Rect.fromLTWH(36, top + 3, 20, 20), reason: icon);
      }
    });

    testWidgets('the pills: Everyone (green), Friends only (cyan), Only you '
        '(light cyan), 26 high, at the right edge of the card', (tester) async {
      await _open(tester);

      final pills = tester
          .widgetList<StatusPill>(find.byType(StatusPill))
          .toList();
      final heading = pills.where(
        (pill) => ['Everyone', 'Friends only', 'Only you'].contains(pill.text),
      );
      expect(heading.map((p) => p.text), [
        'Everyone',
        'Friends only',
        'Only you',
      ]);
      final colors = {for (final p in heading) p.text: (p.background, p.color)};
      expect(colors['Everyone'], (
        AppColors.surfaceSuccessTint,
        AppColors.statusSuccess,
      ));
      expect(colors['Friends only'], (
        AppColors.surfaceTealTint,
        AppColors.accentCyan,
      ));
      expect(colors['Only you'], (
        AppColors.surfaceWarningTint,
        AppColors.textWarning,
      ));
      // The small icon in each pill: the same color as the words.
      final icons = {for (final p in heading) p.text: p.leading};
      for (final (text, asset, color) in [
        ('Everyone', 'assets/icons/globe_12.svg', AppColors.statusSuccess),
        ('Friends only', 'assets/icons/users_12.svg', AppColors.accentCyan),
        ('Only you', 'assets/icons/lock_keyhole_12.svg', AppColors.textWarning),
      ]) {
        expect(
          icons[text],
          isA<StatusPillIcon>()
              .having((icon) => icon.asset, 'asset', asset)
              .having((icon) => icon.color, 'color', color),
          reason: text,
        );
      }
      for (final text in ['Everyone', 'Friends only', 'Only you']) {
        final box = tester.getRect(find.widgetWithText(StatusPill, text));
        expect(box.height, 26, reason: text);
        expect(box.right, 354, reason: text);
      }
      expect(
        tester.getSize(find.widgetWithText(StatusPill, 'Everyone')).width,
        closeTo(91, 2),
      );
    });
  });

  group('the public card', () {
    testWidgets('Public bio: a text area of 118 (label, 6, 94), 16 under the '
        'heading, with the text of the user', (tester) async {
      await _open(tester);

      // 584 + 16 + 62 + 16 = 678.
      expect(_field(tester, 2), const Rect.fromLTWH(36, 678, 318, 118));
      expect(find.text('Public bio'), findsOneWidget);
      expect(_textOf(tester, 2), _bio);
      final bio = tester.widget<AppTextField>(_fields.at(2));
      expect(bio.minLines, 3);
      expect(bio.maxLength, 300);
    });

    testWidgets('the counter counts the characters, out of 300, and follows '
        'the typing', (tester) async {
      await _open(tester);

      final count = _bio.characters.length;
      final counter = find.text('$count / 300');
      expect(counter, findsOneWidget);
      // 678 + 118 + 16 = 812.
      expect(tester.getRect(counter).topLeft, const Offset(36, 812));
      expect(tester.getRect(counter).height, 18);
      final style = tester.widget<Text>(counter).style!;
      expect(style.fontSize, 12);
      expect(style.color, AppColors.textSoft);

      await tester.enterText(
        find.descendant(of: _fields.at(2), matching: find.byType(TextField)),
        'Hello',
      );
      await tester.pump();
      expect(find.text('5 / 300'), findsOneWidget);
      expect(find.text('$count / 300'), findsNothing);
    });

    testWidgets('a letter with accents or an emoji counts as one', (
      tester,
    ) async {
      await _open(tester, profile: _profile(publicBio: 'é😀é'));

      // "é", the emoji, and "e" with a mark: 3 characters.
      expect(find.text('3 / 300'), findsOneWidget);
    });

    testWidgets('no more than 300 characters can be typed', (tester) async {
      await _open(tester);

      await tester.enterText(
        find.descendant(of: _fields.at(2), matching: find.byType(TextField)),
        'x' * 400,
      );
      await tester.pump();

      expect(_textOf(tester, 2).length, 300);
      expect(find.text('300 / 300'), findsOneWidget);
    });

    testWidgets('Music taste: the label, then the genres of the user as chips '
        'with an x (8 apart, 26 high), 16 under it', (tester) async {
      await _open(tester);

      // 812 + 18 + 16 = 846; the chips start 18 + 16 under it.
      expect(
        tester.getRect(find.text('Music taste')).topLeft,
        const Offset(36, 846),
      );
      final soul = tester.getRect(find.widgetWithText(StatusPill, 'Soul'));
      final neo = tester.getRect(
        find.widgetWithText(StatusPill, 'Neo-Psychedelia'),
      );
      final pop = tester.getRect(
        find.widgetWithText(StatusPill, 'Japanese City Pop'),
      );
      expect(soul.topLeft, const Offset(36, 880));
      expect(soul.height, 26);
      expect(neo.left, closeTo(soul.right + 8, 0.01));
      expect(neo.top, soul.top);
      // The third one does not fit on the line: next line, 8 under.
      expect(pop.topLeft, Offset(36, 880 + 26 + 8));
    });

    testWidgets('a genre chip is the chip color with the soft text and an x of '
        '12', (tester) async {
      await _open(tester);

      final soul = tester.widget<StatusPill>(
        find.widgetWithText(StatusPill, 'Soul'),
      );
      expect(soul.background, AppColors.surfaceChip);
      expect(soul.color, AppColors.textSoft);
      final x = tester
          .widgetList<SvgPicture>(
            find.descendant(
              of: find.widgetWithText(StatusPill, 'Soul'),
              matching: find.byType(SvgPicture),
            ),
          )
          .single;
      expect(x.bytesLoader.toString(), contains('assets/icons/x.svg'));
      expect(x.width, 12);
    });

    testWidgets('+ Add genre: the dashed pill of 38 under the chips (16), '
        'as wide as the card inside (318)', (tester) async {
      await _open(tester);

      // The chips end at 880 + 60 = 940.
      expect(
        tester.getRect(find.byType(DashedButton)),
        const Rect.fromLTWH(36, 956, 318, 38),
      );
      expect(find.text('+ Add genre'), findsOneWidget);
    });

    testWidgets('Suggestions: the label, then 6 chips without an x (the genres '
        'of the user are not suggested)', (tester) async {
      await _open(tester);

      // 956 + 38 + 16 = 1010; the chips start 18 + 16 under it.
      expect(
        tester.getRect(find.text('Suggestions')).topLeft,
        const Offset(36, 1010),
      );
      for (final name in const [
        'House',
        'Jazz',
        'Lo-Fi',
        'Synthwave',
        'Hip-Hop',
        'Techno',
      ]) {
        expect(
          find.widgetWithText(StatusPill, name),
          findsOneWidget,
          reason: name,
        );
      }
      final house = tester.getRect(find.widgetWithText(StatusPill, 'House'));
      expect(house.topLeft, const Offset(36, 1044));
      final jazz = tester.getRect(find.widgetWithText(StatusPill, 'Jazz'));
      expect(jazz.left, closeTo(house.right + 8, 0.01));
      // The card ends 16 under the second line: 1044 + 60 + 16 = 1120.
      expect(tester.getRect(find.byType(EditLayerCard).first).bottom, 1120);
      final suggestion = tester.widget<StatusPill>(
        find.widgetWithText(StatusPill, 'House'),
      );
      expect(suggestion.leading, isNull);
      expect(suggestion.background, AppColors.surfaceChip);
    });

    testWidgets('a genre that the user has is not suggested (the case does not '
        'matter)', (tester) async {
      await _open(tester, profile: _profile(genres: ['jazz', 'HIP-HOP']));

      expect(find.widgetWithText(StatusPill, 'House'), findsOneWidget);
      // "jazz" is a chip with an x, and "Jazz" is not a suggestion.
      expect(find.text('Jazz'), findsNothing);
      expect(find.text('jazz'), findsOneWidget);
      expect(find.text('Hip-Hop'), findsNothing);
      expect(find.text('HIP-HOP'), findsOneWidget);
    });

    testWidgets('a user with no genre: no chips, the button, the suggestions', (
      tester,
    ) async {
      await _open(tester, profile: _profile(genres: const []));

      expect(find.text('Music taste'), findsOneWidget);
      expect(find.byType(DashedButton), findsOneWidget);
      expect(find.widgetWithText(StatusPill, 'House'), findsOneWidget);
      // The card is shorter: no row of chips and no gap for it.
      expect(
        tester.getRect(find.byType(EditLayerCard).first).height,
        lessThan(536),
      );
    });

    testWidgets('a user who has 20 genres has no Suggestions (the backend '
        'refuses more, gap G20)', (tester) async {
      await _open(
        tester,
        profile: _profile(genres: [for (var n = 0; n < 20; n++) 'Genre $n']),
      );

      expect(find.text('Suggestions'), findsNothing);
      expect(find.widgetWithText(StatusPill, 'House'), findsNothing);
    });

    testWidgets('19 genres: the Suggestions are still there', (tester) async {
      await _open(
        tester,
        profile: _profile(genres: [for (var n = 0; n < 19; n++) 'Genre $n']),
      );

      expect(find.text('Suggestions'), findsOneWidget);
    });

    testWidgets('a user who has all the suggestions has no Suggestions', (
      tester,
    ) async {
      await _open(
        tester,
        profile: _profile(genres: [...defaultGenreSuggestions]),
      );

      expect(find.text('Suggestions'), findsNothing);
    });

    testWidgets(
      'a screen reader finds a button for each chip: Remove Soul, Add House',
      (tester) async {
        await _open(tester);

        final handle = tester.ensureSemantics();
        expect(find.bySemanticsLabel('Remove Soul'), findsOneWidget);
        expect(find.bySemanticsLabel('Remove Neo-Psychedelia'), findsOneWidget);
        expect(find.bySemanticsLabel('Add House'), findsOneWidget);
        handle.dispose();
      },
    );
  });

  group('the friends-only and the private cards', () {
    testWidgets(
      'a text area of 118 under the heading, and a soft line 16 under '
      'it',
      (tester) async {
        await _open(tester);

        // 1144 + 16 + 62 + 16 = 1238.
        expect(_field(tester, 3), const Rect.fromLTWH(36, 1238, 318, 118));
        expect(find.text('Friends-only bio'), findsOneWidget);
        expect(
          _textOf(tester, 3),
          'Always up for a vinyl swap and a late-night listening session.',
        );
        final friendsNote = tester.getRect(
          find.text('Only your accepted friends can read this.'),
        );
        // 1238 + 118 + 16 = 1372.
        expect(friendsNote.topLeft, const Offset(36, 1372));
        expect(friendsNote.height, 18);

        // 1430 + 16 + 62 + 16 = 1524.
        expect(_field(tester, 4), const Rect.fromLTWH(36, 1524, 318, 118));
        expect(find.text('Private notes'), findsOneWidget);
        expect(
          _textOf(tester, 4),
          'Dig for more Japanese city pop on the next record-store trip.',
        );
        expect(
          tester.getRect(find.text('Nobody else can ever see this.')).topLeft,
          const Offset(36, 1658),
        );
      },
    );

    testWidgets('the 2 soft lines are Inter Regular 12 in the soft color', (
      tester,
    ) async {
      await _open(tester);

      for (final text in const [
        'Only your accepted friends can read this.',
        'Nobody else can ever see this.',
      ]) {
        final style = tester.widget<Text>(find.text(text)).style!;
        expect(style.fontSize, 12, reason: text);
        expect(style.fontWeight, FontWeight.w400, reason: text);
        expect(style.color, AppColors.textSoft, reason: text);
      }
    });

    testWidgets('they have no limit of characters (only the public bio has '
        'one)', (tester) async {
      await _open(tester);

      // All 3 are text areas: 3 lines at least, and 6 at most.
      for (final index in [2, 3, 4]) {
        final area = tester.widget<AppTextField>(_fields.at(index));
        expect(area.minLines, 3, reason: 'field $index');
        expect(area.maxLines, 6, reason: 'field $index');
      }

      expect(tester.widget<AppTextField>(_fields.at(3)).maxLength, isNull);
      expect(tester.widget<AppTextField>(_fields.at(4)).maxLength, isNull);
    });

    testWidgets('no counter for them', (tester) async {
      await _open(tester);

      expect(
        find.textContaining(' / 300'),
        findsOneWidget,
        reason: 'only the bio',
      );
    });
  });

  group('the bar Save changes', () {
    testWidgets('92 high at the bottom of the screen, with the big button '
        '16 under its top', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(PrimaryButton)),
        const Rect.fromLTWH(20, 1900 - 76, 350, 52),
      );
      expect(find.text('Save changes'), findsOneWidget);
    });

    testWidgets('the bar has the color of the page, so the page goes under it '
        'without showing', (tester) async {
      await _open(tester);

      final bar = tester.widget<ColoredBox>(
        find
            .ancestor(
              of: find.byType(PrimaryButton),
              matching: find.byType(ColoredBox),
            )
            .first,
      );
      expect(bar.color, AppColors.backgroundPage);
      expect(
        tester
            .getRect(
              find
                  .ancestor(
                    of: find.byType(PrimaryButton),
                    matching: find.byType(ColoredBox),
                  )
                  .first,
            )
            .height,
        92,
      );
    });

    testWidgets('both Save buttons and + Add genre look active', (
      tester,
    ) async {
      await _open(tester);

      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
        isNotNull,
      );
      expect(
        tester
            .widget<TopBarTextAction>(find.byType(TopBarTextAction))
            .onPressed,
        isNotNull,
      );
      // Not pale (a pale button is a button that is off, 40%).
      expect(
        tester.widget<DashedButton>(find.byType(DashedButton)).onPressed,
        isNotNull,
      );
      expect(
        tester
            .widget<Opacity>(
              find.descendant(
                of: find.byType(DashedButton),
                matching: find.byType(Opacity),
              ),
            )
            .opacity,
        1,
      );
    });
  });

  group('a short screen', () {
    testWidgets('the form scrolls, and the top bar and the bar Save changes '
        'stay where they are', (tester) async {
      await _open(tester, height: 700);

      expect(tester.getTopLeft(find.byType(AppTopBar)).dy, 0);
      expect(tester.getRect(find.byType(PrimaryButton)).bottom, 700 - 24);
      final before = tester.getTopLeft(_fields.first).dy;
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(_fields.first).dy, lessThan(before - 300));
      expect(tester.getTopLeft(find.byType(AppTopBar)).dy, 0);
      expect(tester.getRect(find.byType(PrimaryButton)).bottom, 700 - 24);
    });

    testWidgets('the last card can be reached: it ends 32 above the bar', (
      tester,
    ) async {
      await _open(tester, height: 700);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -5000),
      );
      await tester.pumpAndSettle();

      final bar = tester.getRect(
        find
            .ancestor(
              of: find.byType(PrimaryButton),
              matching: find.byType(ColoredBox),
            )
            .first,
      );
      expect(
        tester.getRect(find.byType(EditLayerCard).last).bottom + 32,
        bar.top,
      );
    });
  });
}
