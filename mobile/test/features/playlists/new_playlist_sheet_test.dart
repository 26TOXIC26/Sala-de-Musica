import 'dart:async';
import 'dart:convert';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/playlists/new_playlist_sheet.dart';
import 'package:app/features/playlists/playlist_permissions_card.dart';
import 'package:app/features/playlists/recently_edited_card.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:app/shared/widgets/app_bottom_sheet.dart';
import 'package:app/shared/widgets/app_switch.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The sheet *New playlist* (mini phase 5.7). The numbers come from the Figma frame "Music
// Room — New playlist" (`17:49930`): the sheet starts 100 from the top of an 844 high
// screen and is 744 high; it opens from the Library.

final _now = DateTime.utc(2026, 10, 27, 12);

Future<FakeAuthBackend> _openLibrary(
  WidgetTester tester, {
  FakeAuthBackend? backend,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake = backend ?? FakeAuthBackend();
  fake
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  await pumpApp(
    tester,
    location: AppRoutes.playlists,
    adapter: fake.adapter,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
  return fake;
}

/// Opens the library and taps *New Playlist*.
Future<FakeAuthBackend> _openSheet(
  WidgetTester tester, {
  FakeAuthBackend? backend,
}) async {
  final fake = await _openLibrary(tester, backend: backend);
  await tester.tap(find.text('New Playlist'));
  await tester.pumpAndSettle();
  return fake;
}

Finder get _sheet => find.byType(NewPlaylistSheet);
Finder _inSheet(Finder finder) => find.descendant(of: _sheet, matching: finder);
Finder get _titleField => _inSheet(find.byType(AppTextField)).at(0);
Finder get _descriptionField => _inSheet(find.byType(AppTextField)).at(1);
Finder _box(Finder field) =>
    find.descendant(of: field, matching: find.byType(EditableText));

PrimaryButton _button(WidgetTester tester) =>
    tester.widget<PrimaryButton>(_inSheet(find.byType(PrimaryButton)));

Future<void> _type(
  WidgetTester tester,
  String title, {
  String? description,
}) async {
  await tester.enterText(_box(_titleField), title);
  if (description != null) {
    await tester.enterText(_box(_descriptionField), description);
  }
  await tester.pump();
}

Future<void> _create(WidgetTester tester) async {
  await tester.tap(_inSheet(find.text('Create playlist')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
}

Color _trackColor(WidgetTester tester, int index) {
  return (tester
              .widget<AnimatedContainer>(
                find.descendant(
                  of: find.byType(AppSwitch).at(index),
                  matching: find.byType(AnimatedContainer),
                ),
              )
              .decoration!
          as BoxDecoration)
      .color!;
}

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('opening', () {
    testWidgets('New Playlist opens the sheet', (tester) async {
      await _openSheet(tester);

      expect(_sheet, findsOneWidget);
      expect(_inSheet(find.text('New playlist')), findsOneWidget);
    });

    testWidgets(
      'Create Playlist (the card at the end of the Library) opens it too',
      (tester) async {
        await _openLibrary(tester, size: const Size(390, 1300));

        await tester.tap(find.text('Create Playlist'));
        await tester.pumpAndSettle();

        expect(_sheet, findsOneWidget);
      },
    );

    testWidgets(
      'nothing is sent when it opens, and it asks the backend nothing '
      'more',
      (tester) async {
        final backend = await _openSheet(tester);

        expect(backend.createdPlaylists, isEmpty);
        expect(backend.playlistsCalls, 1);
      },
    );

    testWidgets(
      'it covers the whole screen: the bottom bar of the tabs is under it, '
      'so a tap there changes nothing',
      (tester) async {
        await _openSheet(tester);

        await tester.tapAt(const Offset(195, 810));
        await tester.pumpAndSettle();
        expect(_sheet, findsOneWidget);
        expect(find.byType(AppBottomBar), findsOneWidget);

        // Where the label *Events* of the bar is, the sheet is on top: the tab stays.
        await tester.tapAt(tester.getCenter(find.text('Events')));
        await tester.pumpAndSettle();
        expect(_sheet, findsOneWidget);
        expect(find.text('Crate Library'), findsOneWidget);
      },
    );

    testWidgets('the arrow closes it, and nothing is made', (tester) async {
      final backend = await _openSheet(tester);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(_sheet, findsNothing);
      expect(backend.createdPlaylists, isEmpty);
    });

    testWidgets('the profile button of the top bar opens the Profile tab', (
      tester,
    ) async {
      await _openSheet(tester);

      await tester.tap(
        find.descendant(
          of: find.byType(AppTopBar).last,
          matching: find.byTooltip('Profile'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(_sheet, findsNothing);
    });
  });

  group('the look (Figma 17:49930)', () {
    testWidgets(
      'the sheet is 744 high at the bottom: it starts 100 from the top',
      (tester) async {
        await _openSheet(tester);

        expect(
          tester.getRect(find.byType(AppBottomSheet)),
          const Rect.fromLTRB(0, 100, 390, 844),
        );
      },
    );

    testWidgets(
      'the top bar: SALA DE MUSICA and New playlist, 64 high under the handle',
      (tester) async {
        await _openSheet(tester);

        expect(
          tester.getRect(
            find.descendant(of: _sheet, matching: find.byType(AppTopBar)),
          ),
          const Rect.fromLTWH(0, 122, 390, 64),
        );
        expect(_inSheet(find.text('SALA DE MUSICA')), findsOneWidget);
      },
    );

    testWidgets(
      'the Title field: 20 from the sides, 212 from the top, label of 18, '
      'a box of 48 under it',
      (tester) async {
        await _openSheet(tester);

        expect(
          tester.getRect(_titleField),
          const Rect.fromLTWH(20, 212, 350, 72),
        );
        expect(_inSheet(find.text('Title')), findsOneWidget);
        expect(_inSheet(find.text('Name your playlist')), findsOneWidget);
      },
    );

    testWidgets('the Description field: 24 under, a box of 94', (tester) async {
      await _openSheet(tester);

      expect(
        tester.getRect(_descriptionField),
        const Rect.fromLTWH(20, 308, 350, 118),
      );
      expect(_inSheet(find.text('Description (optional)')), findsOneWidget);
      expect(
        _inSheet(find.text('Set the mood in a few words…')),
        findsOneWidget,
      );
    });

    testWidgets(
      'the two switches are in a box of 161, 24 under the description',
      (tester) async {
        await _openSheet(tester);

        expect(
          tester.getRect(find.byType(PlaylistPermissionsCard)),
          const Rect.fromLTWH(20, 450, 350, 161),
        );
      },
    );

    testWidgets(
      'the big button: 24 under the box, 52 high, as wide as the fields',
      (tester) async {
        await _openSheet(tester);

        expect(
          tester.getRect(_inSheet(find.byType(PrimaryButton))),
          const Rect.fromLTWH(20, 635, 350, 52),
        );
        expect(_inSheet(find.text('Create playlist')), findsOneWidget);
      },
    );

    testWidgets(
      'Public playlist is on and Only invited people can edit is off',
      (tester) async {
        await _openSheet(tester);

        expect(_trackColor(tester, 0), AppColors.actionPrimary);
        expect(_trackColor(tester, 1), AppColors.surfaceRaised);
      },
    );
  });

  group('the title is needed', () {
    testWidgets(
      'the button is pale at first, with words it is ready, with only '
      'spaces it is pale again',
      (tester) async {
        await _openSheet(tester);
        expect(_button(tester).onPressed, isNull);

        await _type(tester, 'Late Night');
        expect(_button(tester).onPressed, isNotNull);

        await _type(tester, '   ');
        expect(_button(tester).onPressed, isNull);
      },
    );

    testWidgets('no message while the user has not left the field', (
      tester,
    ) async {
      await _openSheet(tester);

      expect(find.text('Give your playlist a name.'), findsNothing);
    });

    testWidgets(
      'while the cursor is in the empty field there is no message yet',
      (tester) async {
        await _openSheet(tester);

        await tester.tap(_box(_titleField));
        await tester.pump();

        expect(find.text('Give your playlist a name.'), findsNothing);
      },
    );

    testWidgets('after the user leaves the empty field: the message shows, and '
        'it goes when there are words', (tester) async {
      await _openSheet(tester);

      await tester.tap(_box(_titleField));
      await tester.pump();
      await tester.tap(_box(_descriptionField));
      await tester.pump();
      expect(find.text('Give your playlist a name.'), findsOneWidget);

      await _type(tester, 'Late Night');
      expect(find.text('Give your playlist a name.'), findsNothing);
    });

    testWidgets('201 characters: the message says 200, the button is pale', (
      tester,
    ) async {
      await _openSheet(tester);

      await _type(tester, 'x' * 201);
      await tester.tap(_box(_descriptionField));
      await tester.pump();

      expect(find.text('Use 200 characters or fewer.'), findsOneWidget);
      expect(_button(tester).onPressed, isNull);

      await _type(tester, 'x' * 200);
      expect(_button(tester).onPressed, isNotNull);
    });

    testWidgets('a description is not needed', (tester) async {
      await _openSheet(tester);

      await _type(tester, 'Only a title');

      expect(_button(tester).onPressed, isNotNull);
    });
  });

  group('a short window and a long description', () {
    testWidgets(
      'a short window scrolls the sheet; at the end there are 32 pixels '
      'under the button',
      (tester) async {
        tester.view.physicalSize = const Size(390, 420);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await _openLibrary(tester, size: const Size(390, 420));
        await tester.tap(find.text('New Playlist'));
        await tester.pumpAndSettle();

        await tester.drag(_inSheet(find.text('Title')), const Offset(0, -2000));
        await tester.pumpAndSettle();

        final scroll = find.descendant(
          of: find.byType(AppBottomSheet),
          matching: find.byType(SingleChildScrollView),
        );
        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(scroll).bottom -
              tester.getRect(_inSheet(find.byType(PrimaryButton))).bottom,
          32,
        );
      },
    );

    testWidgets(
      'the description grows with its lines, up to 6, then it scrolls',
      (tester) async {
        await _openSheet(tester);
        Future<double> heightWith(int lines) async {
          await tester.enterText(
            _box(_descriptionField),
            List.generate(lines, (i) => 'line ${i + 1}').join('\n'),
          );
          await tester.pump();
          return tester.getSize(_descriptionField).height;
        }

        final three = await heightWith(3);
        final six = await heightWith(6);
        final ten = await heightWith(10);

        expect(three, 118);
        expect(six, greaterThan(three));
        expect(ten, six);
      },
    );
  });

  group('the switches', () {
    testWidgets('a tap on a row changes its switch, and only that one', (
      tester,
    ) async {
      await _openSheet(tester);

      await tester.tap(find.text('Public playlist'));
      await tester.pumpAndSettle();
      expect(_trackColor(tester, 0), AppColors.surfaceRaised);
      expect(_trackColor(tester, 1), AppColors.surfaceRaised);

      await tester.tap(find.text('Only invited people can edit'));
      await tester.pumpAndSettle();
      expect(_trackColor(tester, 0), AppColors.surfaceRaised);
      expect(_trackColor(tester, 1), AppColors.actionPrimary);

      await tester.tap(find.text('Public playlist'));
      await tester.pumpAndSettle();
      expect(_trackColor(tester, 0), AppColors.actionPrimary);
    });
  });

  group('making the playlist', () {
    testWidgets('sends the title, the description and the two switches', (
      tester,
    ) async {
      final backend = await _openSheet(tester);

      await _type(
        tester,
        '  Late Night Synthesis ',
        description: 'Set the mood\n',
      );
      await tester.tap(find.text('Public playlist'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Only invited people can edit'));
      await tester.pumpAndSettle();
      await _create(tester);

      expect(backend.createdPlaylists, [
        {
          'title': 'Late Night Synthesis',
          'description': 'Set the mood',
          'is_public': false,
          'requires_license': true,
        },
      ]);
    });

    testWidgets('only a title: public, everybody can edit, no description', (
      tester,
    ) async {
      final backend = await _openSheet(tester);

      await _type(tester, 'Just a title');
      await _create(tester);

      expect(backend.createdPlaylists, [
        {'title': 'Just a title', 'is_public': true, 'requires_license': false},
      ]);
    });

    testWidgets(
      'the sheet closes and the Library shows the new playlist first, '
      'without asking the backend again',
      (tester) async {
        final backend = await _openSheet(tester);

        await _type(tester, 'Brand New Crate');
        await _create(tester);

        expect(_sheet, findsNothing);
        // The new playlist is the newest: it is the big card.
        expect(
          find.descendant(
            of: find.byType(RecentlyEditedCard),
            matching: find.text('Brand New Crate'),
          ),
          findsOneWidget,
        );
        expect(find.text('Solo crate'), findsOneWidget);
        expect(find.text('0 tracks'), findsOneWidget);
        expect(backend.playlistsCalls, 1);
        // The seed playlist is still there, in the grid.
        expect(find.text('2 curated lists · 1 collaborative'), findsOneWidget);
      },
    );

    testWidgets(
      'made from another tab: the first tab opens, with the new playlist',
      (tester) async {
        await _openLibrary(tester);
        await tester.tap(find.text('Shared With You'));
        await tester.pump();
        expect(find.text('Nothing shared yet'), findsOneWidget);

        await tester.tap(find.text('New Playlist'));
        await tester.pumpAndSettle();
        await _type(tester, 'From another tab');
        await _create(tester);

        expect(find.text('Nothing shared yet'), findsNothing);
        expect(
          tester.widget<Text>(find.text('Your Playlists')).style!.color,
          AppColors.actionPrimary,
        );
        expect(find.text('From another tab'), findsOneWidget);
      },
    );

    testWidgets(
      'a private playlist with the license is in the library, and the '
      'padlock of its card is closed',
      (tester) async {
        await _openSheet(tester);

        await _type(tester, 'Private one');
        await tester.tap(find.text('Public playlist'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Only invited people can edit'));
        await tester.pumpAndSettle();
        await _create(tester);

        expect(find.text('Private one'), findsOneWidget);
        expect(iconNamed('lock_open_14.svg'), findsNothing);
      },
    );

    testWidgets('the same playlist made twice is two playlists', (
      tester,
    ) async {
      final backend = await _openSheet(tester);
      await _type(tester, 'Twice');
      await _create(tester);

      await tester.tap(find.text('New Playlist'));
      await tester.pumpAndSettle();
      await _type(tester, 'Twice');
      await _create(tester);

      expect(backend.createdPlaylists, hasLength(2));
      expect(find.text('3 curated lists · 1 collaborative'), findsOneWidget);
    });
  });

  group('while it waits for the backend', () {
    testWidgets(
      'the button shows the spinner; a second tap sends nothing more; the '
      'back button and the fields do nothing',
      (tester) async {
        final answer = Completer<ResponseBody>();
        final backend = FakeAuthBackend()
          ..createPlaylistAnswer = (options) => answer.future;
        await _openSheet(tester, backend: backend);
        await _type(tester, 'Slow one');

        await tester.tap(_inSheet(find.text('Create playlist')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(_button(tester).isLoading, isTrue);
        expect(tester.widget<AppTextField>(_titleField).enabled, isFalse);
        expect(tester.widget<AppTextField>(_descriptionField).enabled, isFalse);
        // The switches do nothing now.
        await tester.tap(find.text('Public playlist'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(_trackColor(tester, 0), AppColors.actionPrimary);
        // A second tap on the button sends nothing more.
        await tester.tap(_inSheet(find.byType(PrimaryButton)));
        await tester.pump();
        expect(backend.createdPlaylists, hasLength(1));
        // The back button does not close the sheet.
        await tester.tap(find.byTooltip('Close'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(_sheet, findsOneWidget);
        // The profile button does nothing either.
        await tester.tap(
          find.descendant(
            of: find.byType(AppTopBar).last,
            matching: find.byTooltip('Profile'),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(_sheet, findsOneWidget);

        answer.complete(
          jsonAnswer(
            jsonEncode(samplePlaylist(id: 'n', title: 'Slow one', tracks: [])),
            201,
          ),
        );
        await tester.pumpAndSettle();
        expect(_sheet, findsNothing);
        expect(find.text('Slow one'), findsOneWidget);
      },
    );
  });

  group('a problem', () {
    testWidgets(
      'a refusal about the title (400) shows under the title; the sheet '
      'stays, and typing takes the message away',
      (tester) async {
        final backend = FakeAuthBackend()
          ..createPlaylistAnswer = (options) async => jsonAnswer(
            '{"title": ["Ensure this field has no more than 200 characters."]}',
            400,
          );
        await _openSheet(tester, backend: backend);

        await _type(tester, 'A title');
        await _create(tester);

        expect(_sheet, findsOneWidget);
        expect(
          find.text('Ensure this field has no more than 200 characters.'),
          findsOneWidget,
        );
        expect(find.byType(AppBanner), findsNothing);
        // The button is ready again, and the text is kept.
        expect(_button(tester).isLoading, isFalse);
        expect(_button(tester).onPressed, isNotNull);

        await _type(tester, 'A title!');
        expect(
          find.text('Ensure this field has no more than 200 characters.'),
          findsNothing,
        );
      },
    );

    testWidgets('a server that is off shows a banner above the button, keeps '
        'every word, and the user can try again', (tester) async {
      var serverIsBack = false;
      final backend = FakeAuthBackend();
      backend.createPlaylistAnswer = (options) async {
        if (!serverIsBack) return _serverIsOff(options);
        return jsonAnswer(
          jsonEncode(samplePlaylist(id: 'n', title: 'Try twice', tracks: [])),
          201,
        );
      };
      await _openSheet(tester, backend: backend);
      await _type(tester, 'Try twice', description: 'Some words');

      await _create(tester);

      expect(_sheet, findsOneWidget);
      expect(_inSheet(find.byType(AppBanner)), findsOneWidget);
      // The banner is right above the button (20 between them).
      expect(
        tester.getRect(_inSheet(find.byType(PrimaryButton))).top -
            tester.getRect(_inSheet(find.byType(AppBanner))).bottom,
        20,
      );
      expect(
        tester.widget<EditableText>(_box(_titleField)).controller.text,
        'Try twice',
      );
      expect(
        tester.widget<EditableText>(_box(_descriptionField)).controller.text,
        'Some words',
      );

      serverIsBack = true;
      await _create(tester);

      expect(_sheet, findsNothing);
      expect(find.text('Try twice'), findsOneWidget);
    });

    testWidgets('writing again takes the banner away', (tester) async {
      final backend = FakeAuthBackend()..createPlaylistAnswer = _serverIsOff;
      await _openSheet(tester, backend: backend);
      await _type(tester, 'One');
      await _create(tester);
      expect(_inSheet(find.byType(AppBanner)), findsOneWidget);

      await _type(tester, 'One!');

      expect(_inSheet(find.byType(AppBanner)), findsNothing);
    });

    testWidgets('a login that is dead (401) is a banner too', (tester) async {
      final backend = FakeAuthBackend()
        ..createPlaylistAnswer = (options) async => jsonAnswer(
          '{"detail": "Token is invalid", "code": "token_not_valid"}',
          401,
        );
      await _openSheet(tester, backend: backend);
      await _type(tester, 'One');

      await _create(tester);

      expect(_inSheet(find.byType(AppBanner)), findsOneWidget);
    });
  });

  group('when the Library has no list yet', () {
    testWidgets(
      'a playlist made while the list failed to load: the list is loaded '
      'again and has the new playlist',
      (tester) async {
        var serverIsBack = false;
        final backend = FakeAuthBackend()
          ..playlistsAnswer = (options) async {
            if (!serverIsBack) return _serverIsOff(options);
            return jsonAnswer(
              jsonEncode([
                samplePlaylist(id: 'n', title: 'Made late', tracks: []),
              ]),
              200,
            );
          };
        await _openLibrary(tester, backend: backend);
        expect(find.text('Try again'), findsOneWidget);

        serverIsBack = true;
        await tester.tap(find.text('New Playlist'));
        await tester.pumpAndSettle();
        await _type(tester, 'Made late');
        await _create(tester);
        await tester.pumpAndSettle();

        expect(find.text('Try again'), findsNothing);
        expect(find.text('Made late'), findsWidgets);
      },
    );
  });
}
