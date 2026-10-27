import 'dart:async';
import 'dart:convert';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/playlists/editor_header_card.dart';
import 'package:app/features/playlists/playlist_permissions_card.dart';
import 'package:app/features/playlists/playlist_settings_sheet.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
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

// The sheet *Playlist settings* (mini phase 5.14). The numbers come from the Figma frame "Music
// Room — Playlist settings" (`17:49986`): it is the sheet *New playlist* with the values of the
// playlist, and the sheet starts 100 from the top of an 844 high screen and is 744 high. It
// opens from the gear of the header card of the editor, for the owner only.

const _id = 'p-settings';
final _now = DateTime.utc(2026, 10, 27, 12);

const _description =
    'Analog modular & drone for the hours after midnight. A shared '
    'collection of warm synths and slow-burning electronics.';

Map<String, Object?> _playlist({
  String title = 'Late Night Synthesis',
  String description = _description,
  bool isPublic = false,
  bool license = true,
  String role = 'OWNER',
}) => samplePlaylist(
  id: _id,
  title: title,
  description: description,
  creatorName: 'Maya',
  isPublic: isPublic,
  requiresLicense: license,
  myRole: role,
  tracks: [samplePlaylistTrack()],
);

Future<FakeAuthBackend> _openEditor(
  WidgetTester tester, {
  FakeAuthBackend? backend,
  Map<String, Object?>? playlist,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake = backend ?? FakeAuthBackend();
  fake
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..playlists = [playlist ?? _playlist()];
  await pumpApp(
    tester,
    location: '/playlists/$_id',
    adapter: fake.adapter,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
  return fake;
}

Future<FakeAuthBackend> _openSheet(
  WidgetTester tester, {
  FakeAuthBackend? backend,
  Map<String, Object?>? playlist,
}) async {
  final fake = await _openEditor(tester, backend: backend, playlist: playlist);
  await tester.tap(iconNamed('sliders_14.svg'));
  await tester.pumpAndSettle();
  return fake;
}

Finder get _sheet => find.byType(PlaylistSettingsSheet);
Finder _inSheet(Finder finder) => find.descendant(of: _sheet, matching: finder);
Finder get _titleField => _inSheet(find.byType(AppTextField)).at(0);
Finder get _descriptionField => _inSheet(find.byType(AppTextField)).at(1);
Finder _box(Finder field) =>
    find.descendant(of: field, matching: find.byType(EditableText));

PrimaryButton _button(WidgetTester tester) =>
    tester.widget<PrimaryButton>(_inSheet(find.byType(PrimaryButton)));

String _text(WidgetTester tester, Finder field) =>
    tester.widget<EditableText>(_box(field)).controller.text;

Future<void> _type(
  WidgetTester tester, {
  String? title,
  String? description,
}) async {
  if (title != null) await tester.enterText(_box(_titleField), title);
  if (description != null) {
    await tester.enterText(_box(_descriptionField), description);
  }
  await tester.pump();
}

Future<void> _save(WidgetTester tester) async {
  await tester.tap(_inSheet(find.text('Save changes')));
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
    testWidgets('the gear of the header card opens the sheet', (tester) async {
      await _openEditor(tester);
      expect(_sheet, findsNothing);

      await tester.tap(iconNamed('sliders_14.svg'));
      await tester.pumpAndSettle();

      expect(_sheet, findsOneWidget);
      expect(_inSheet(find.text('Playlist settings')), findsOneWidget);
    });

    testWidgets('the owner has the gear; an editor and a viewer do not', (
      tester,
    ) async {
      await _openEditor(tester);
      expect(iconNamed('sliders_14.svg'), findsOneWidget);

      for (final role in ['EDITOR', 'VIEWER']) {
        await _openEditor(tester, playlist: _playlist(role: role));
        expect(iconNamed('sliders_14.svg'), findsNothing, reason: role);
        expect(iconNamed('share_15.svg'), findsOneWidget, reason: role);
      }
    });

    testWidgets('a user who only sees a public playlist has no gear', (
      tester,
    ) async {
      final playlist = {
        ..._playlist(isPublic: true, license: false),
        'my_role': null,
      };

      await _openEditor(tester, playlist: playlist);

      expect(iconNamed('sliders_14.svg'), findsNothing);
    });

    testWidgets('the arrow closes it, and nothing is sent', (tester) async {
      final backend = await _openSheet(tester);

      await tester.tap(iconNamed('chevron_down.svg'));
      await tester.pumpAndSettle();

      expect(_sheet, findsNothing);
      expect(backend.patchedPlaylists, isEmpty);
    });

    testWidgets('the profile button of the top bar opens the Profile tab', (
      tester,
    ) async {
      await _openSheet(tester);

      await tester.tap(
        find.descendant(of: _sheet, matching: find.byType(TopBarProfileButton)),
      );
      await tester.pumpAndSettle();

      expect(_sheet, findsNothing);
      expect(find.byType(ProfilePage), findsOneWidget);
    });
  });

  group('the look (Figma 17:49986)', () {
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
      'the top bar: MUSIC ROOM and Playlist settings, 64 high under the handle',
      (tester) async {
        await _openSheet(tester);

        expect(
          tester.getRect(
            find.descendant(of: _sheet, matching: find.byType(AppTopBar)),
          ),
          const Rect.fromLTWH(0, 122, 390, 64),
        );
        expect(_inSheet(find.text('MUSIC ROOM')), findsOneWidget);
      },
    );

    testWidgets(
      'the Title field: 212 from the top, with its label, a box of 48',
      (tester) async {
        await _openSheet(tester);

        expect(
          tester.getRect(_titleField),
          const Rect.fromLTWH(20, 212, 350, 72),
        );
        expect(_inSheet(find.text('Title')), findsOneWidget);
      },
    );

    testWidgets('the Description field: 24 under the title, 118 high', (
      tester,
    ) async {
      await _openSheet(tester);

      expect(
        tester.getRect(_descriptionField),
        const Rect.fromLTWH(20, 308, 350, 118),
      );
      expect(_inSheet(find.text('Description (optional)')), findsOneWidget);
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

    testWidgets('the big button Save changes: 24 under the box, 52 high', (
      tester,
    ) async {
      await _openSheet(tester);

      expect(
        tester.getRect(_inSheet(find.byType(PrimaryButton))),
        const Rect.fromLTWH(20, 635, 350, 52),
      );
      expect(_inSheet(find.text('Save changes')), findsOneWidget);
      expect(_inSheet(find.text('Create playlist')), findsNothing);
    });
  });

  group('the fields start with what the playlist has', () {
    testWidgets('the title and the description of the playlist', (
      tester,
    ) async {
      await _openSheet(tester);

      expect(_text(tester, _titleField), 'Late Night Synthesis');
      expect(_text(tester, _descriptionField), _description);
    });

    testWidgets('a playlist with no description: the field is empty', (
      tester,
    ) async {
      await _openSheet(tester, playlist: _playlist(description: ''));

      expect(_text(tester, _descriptionField), '');
    });

    testWidgets(
      'a private playlist with the license (the frame of Figma): Public is off, Only invited is on',
      (tester) async {
        await _openSheet(tester);

        expect(_trackColor(tester, 0), AppColors.surfaceRaised);
        expect(_trackColor(tester, 1), AppColors.actionPrimary);
      },
    );

    testWidgets(
      'a public playlist with no license: Public is on, Only invited is off',
      (tester) async {
        await _openSheet(
          tester,
          playlist: _playlist(isPublic: true, license: false),
        );

        expect(_trackColor(tester, 0), AppColors.actionPrimary);
        expect(_trackColor(tester, 1), AppColors.surfaceRaised);
      },
    );

    testWidgets(
      'a public playlist with the license, and a private one with no license',
      (tester) async {
        await _openSheet(
          tester,
          playlist: _playlist(isPublic: true, license: true),
        );
        expect(_trackColor(tester, 0), AppColors.actionPrimary);
        expect(_trackColor(tester, 1), AppColors.actionPrimary);

        await tester.tap(iconNamed('chevron_down.svg'));
        await tester.pumpAndSettle();
        await _openSheet(
          tester,
          playlist: _playlist(isPublic: false, license: false),
        );
        expect(_trackColor(tester, 0), AppColors.surfaceRaised);
        expect(_trackColor(tester, 1), AppColors.surfaceRaised);
      },
    );

    testWidgets('the button is active at first (the title is fine)', (
      tester,
    ) async {
      await _openSheet(tester);

      expect(_button(tester).onPressed, isNotNull);
    });
  });

  group('the title is needed', () {
    testWidgets('an empty title: the button is pale', (tester) async {
      await _openSheet(tester);

      await _type(tester, title: '');

      expect(_button(tester).onPressed, isNull);
    });

    testWidgets('only spaces: the button is pale too', (tester) async {
      await _openSheet(tester);

      await _type(tester, title: '   ');

      expect(_button(tester).onPressed, isNull);
    });

    testWidgets('no message while the user is in the field', (tester) async {
      await _openSheet(tester);

      await _type(tester, title: '');

      expect(_inSheet(find.text('Give your playlist a name.')), findsNothing);
    });

    testWidgets('201 characters: the message says 200, the button is pale', (
      tester,
    ) async {
      await _openSheet(tester);
      await tester.tap(_box(_titleField));
      await tester.pump();

      await _type(tester, title: 'x' * 201);
      // The user leaves the field.
      await tester.tap(_box(_descriptionField));
      await tester.pump();

      expect(
        _inSheet(find.text('Use 200 characters or fewer.')),
        findsOneWidget,
      );
      expect(_button(tester).onPressed, isNull);
    });

    testWidgets('200 characters are fine', (tester) async {
      await _openSheet(tester);

      await _type(tester, title: 'x' * 200);

      expect(_button(tester).onPressed, isNotNull);
    });
  });

  group('a short window and a long description', () {
    testWidgets(
      'a short window scrolls the sheet; at the end there are 32 pixels under the button',
      (tester) async {
        tester.view.physicalSize = const Size(390, 420);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await _openEditor(tester, size: const Size(390, 420));
        await tester.tap(iconNamed('sliders_14.svg'));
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

  group('the hints of the empty fields', () {
    testWidgets(
      'an empty title shows Name your playlist, an empty description shows the mood hint',
      (tester) async {
        await _openSheet(tester);

        await _type(tester, title: '', description: '');

        expect(_inSheet(find.text('Name your playlist')), findsOneWidget);
        expect(
          _inSheet(find.text('Set the mood in a few words…')),
          findsOneWidget,
        );
      },
    );
  });

  group('the switches', () {
    testWidgets('a tap on a row changes its switch, and only that one', (
      tester,
    ) async {
      await _openSheet(
        tester,
        playlist: _playlist(isPublic: true, license: false),
      );

      await tester.tap(find.text('Only invited people can edit'));
      await tester.pumpAndSettle();

      expect(_trackColor(tester, 0), AppColors.actionPrimary);
      expect(_trackColor(tester, 1), AppColors.actionPrimary);

      await tester.tap(find.text('Public playlist'));
      await tester.pumpAndSettle();

      expect(_trackColor(tester, 0), AppColors.surfaceRaised);
      expect(_trackColor(tester, 1), AppColors.actionPrimary);
    });
  });

  group('saving', () {
    testWidgets('nothing changed: the sheet closes and nothing is sent', (
      tester,
    ) async {
      final backend = await _openSheet(tester);

      await _save(tester);

      expect(_sheet, findsNothing);
      expect(backend.patchedPlaylists, isEmpty);
    });

    testWidgets(
      'only the title changed: only the title is sent, with no spaces around it',
      (tester) async {
        final backend = await _openSheet(tester);

        await _type(tester, title: '  Morning Pour Over  ');
        await _save(tester);

        expect(backend.patchedPlaylists, [
          {'title': 'Morning Pour Over'},
        ]);
        expect(_sheet, findsNothing);
      },
    );

    testWidgets('only the description changed', (tester) async {
      final backend = await _openSheet(tester);

      await _type(tester, description: 'Slow synths.');
      await _save(tester);

      expect(backend.patchedPlaylists, [
        {'description': 'Slow synths.'},
      ]);
    });

    testWidgets('the description cleared is sent as an empty text', (
      tester,
    ) async {
      final backend = await _openSheet(tester);

      await _type(tester, description: '');
      await _save(tester);

      expect(backend.patchedPlaylists, [
        {'description': ''},
      ]);
    });

    testWidgets(
      'only a switch changed: only that rule is sent (also when it goes to false)',
      (tester) async {
        final backend = await _openSheet(tester);

        await tester.tap(find.text('Only invited people can edit'));
        await tester.pumpAndSettle();
        await _save(tester);

        expect(backend.patchedPlaylists, [
          {'requires_license': false},
        ]);
      },
    );

    testWidgets('everything changed at once', (tester) async {
      final backend = await _openSheet(tester);

      await _type(tester, title: 'New name', description: 'New words');
      await tester.tap(find.text('Public playlist'));
      await tester.tap(find.text('Only invited people can edit'));
      await tester.pumpAndSettle();
      await _save(tester);

      expect(backend.patchedPlaylists.single, {
        'title': 'New name',
        'description': 'New words',
        'is_public': true,
        'requires_license': false,
      });
    });

    testWidgets('a change that is put back before saving sends nothing', (
      tester,
    ) async {
      final backend = await _openSheet(tester);

      await _type(tester, title: 'Other');
      await _type(tester, title: 'Late Night Synthesis');
      await tester.tap(find.text('Public playlist'));
      await tester.pumpAndSettle();
      expect(_trackColor(tester, 0), AppColors.actionPrimary);
      await tester.tap(find.text('Public playlist'));
      await tester.pumpAndSettle();
      expect(_trackColor(tester, 0), AppColors.surfaceRaised);
      await _save(tester);

      expect(backend.patchedPlaylists, isEmpty);
    });

    testWidgets(
      'the editor shows the new settings at once: the title, and the Private pill',
      (tester) async {
        await _openSheet(
          tester,
          playlist: _playlist(isPublic: true, license: false),
        );

        await _type(tester, title: 'Morning Pour Over');
        await tester.tap(find.text('Public playlist'));
        await tester.pumpAndSettle();
        await _save(tester);

        expect(find.text('Morning Pour Over'), findsOneWidget);
        expect(find.text('Late Night Synthesis'), findsNothing);
        final card = tester.widget<EditorHeaderCard>(
          find.byType(EditorHeaderCard),
        );
        expect(card.title, 'Morning Pour Over');
        expect(card.isPublic, isFalse);
      },
    );

    testWidgets('the sheet opens again with the new values', (tester) async {
      await _openSheet(tester);
      await _type(tester, title: 'Renamed', description: 'Other words');
      await _save(tester);

      await tester.tap(iconNamed('sliders_14.svg'));
      await tester.pumpAndSettle();

      expect(_text(tester, _titleField), 'Renamed');
      expect(_text(tester, _descriptionField), 'Other words');
    });

    testWidgets(
      'a rule that was turned off lets the others edit: the editor shows Add Track to a viewer... of the owner stays',
      (tester) async {
        await _openSheet(tester);

        await tester.tap(find.text('Only invited people can edit'));
        await tester.pumpAndSettle();
        await _save(tester);

        // The owner can always change the songs.
        expect(find.text('Add Track'), findsOneWidget);
      },
    );
  });

  group('while it waits for the backend', () {
    testWidgets(
      'the button has a spinner, the fields and the switches do nothing, and the sheet cannot be closed',
      (tester) async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()
          ..patchPlaylistAnswer = (options) async {
            await gate.future;
            return jsonAnswer(jsonEncode(_playlist(title: 'Renamed')), 200);
          };
        await _openSheet(tester, backend: backend);
        await _type(tester, title: 'Renamed');

        await tester.tap(_inSheet(find.text('Save changes')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(_button(tester).isLoading, isTrue);
        expect(tester.widget<AppTextField>(_titleField).enabled, isFalse);
        expect(tester.widget<AppTextField>(_descriptionField).enabled, isFalse);
        await tester.tap(find.text('Public playlist'));
        await tester.pump();
        expect(_trackColor(tester, 0), AppColors.surfaceRaised);
        // The arrow and the dimmed page do nothing now.
        await tester.tap(iconNamed('chevron_down.svg'));
        await tester.tapAt(const Offset(195, 20));
        await tester.pump(const Duration(milliseconds: 400));
        expect(_sheet, findsOneWidget);

        gate.complete();
        await tester.pumpAndSettle();
        expect(_sheet, findsNothing);
        expect(find.text('Renamed'), findsOneWidget);
      },
    );

    testWidgets('a second tap does not send it twice', (tester) async {
      final gate = Completer<void>();
      final backend = FakeAuthBackend()
        ..patchPlaylistAnswer = (options) async {
          await gate.future;
          return jsonAnswer(jsonEncode(_playlist(title: 'Renamed')), 200);
        };
      await _openSheet(tester, backend: backend);
      await _type(tester, title: 'Renamed');

      await tester.tap(_inSheet(find.text('Save changes')));
      await tester.pump();
      await tester.tap(
        _inSheet(find.byType(PrimaryButton)),
        warnIfMissed: false,
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(backend.patchedPlaylists, hasLength(1));
      gate.complete();
      await tester.pumpAndSettle();
    });
  });

  group('a problem', () {
    testWidgets(
      'a title that the backend refuses shows under the title, not in a banner',
      (tester) async {
        final backend = FakeAuthBackend()
          ..patchPlaylistAnswer = (options) async => jsonAnswer(
            '{"title": ["A playlist with this title is not allowed."]}',
            400,
          );
        await _openSheet(tester, backend: backend);
        await _type(tester, title: 'Nope');

        await _save(tester);

        expect(_sheet, findsOneWidget);
        expect(
          _inSheet(find.text('A playlist with this title is not allowed.')),
          findsOneWidget,
        );
        expect(find.byType(AppBanner), findsNothing);
        expect(_button(tester).isLoading, isFalse);
      },
    );

    testWidgets('writing in the title takes the message of the backend away', (
      tester,
    ) async {
      final backend = FakeAuthBackend()
        ..patchPlaylistAnswer = (options) async =>
            jsonAnswer('{"title": ["Not allowed."]}', 400);
      await _openSheet(tester, backend: backend);
      await _type(tester, title: 'Nope');
      await _save(tester);
      expect(_inSheet(find.text('Not allowed.')), findsOneWidget);

      await _type(tester, title: 'Better');

      expect(_inSheet(find.text('Not allowed.')), findsNothing);
    });

    testWidgets(
      'a server that is off shows a red banner above the button, keeps the sheet and the values',
      (tester) async {
        final backend = FakeAuthBackend()..patchPlaylistAnswer = _serverIsOff;
        await _openSheet(tester, backend: backend);
        await _type(tester, title: 'Renamed');

        await _save(tester);

        expect(_sheet, findsOneWidget);
        final banner = tester.widget<AppBanner>(find.byType(AppBanner));
        expect(banner.kind, AppBannerKind.error);
        expect(
          tester.getRect(find.byType(AppBanner)).bottom + 20,
          tester.getRect(_inSheet(find.byType(PrimaryButton))).top,
        );
        expect(_text(tester, _titleField), 'Renamed');
        expect(_button(tester).isLoading, isFalse);
        // The editor behind still has the old title.
        expect(
          tester.widget<EditorHeaderCard>(find.byType(EditorHeaderCard)).title,
          'Late Night Synthesis',
        );
      },
    );

    testWidgets('a 403 says the sentence of the backend', (tester) async {
      final backend = FakeAuthBackend()
        ..patchPlaylistAnswer = (options) async => jsonAnswer(
          '{"detail": "Only the playlist creator can change this playlist."}',
          403,
        );
      await _openSheet(tester, backend: backend);
      await _type(tester, title: 'Renamed');

      await _save(tester);

      expect(
        tester.widget<AppBanner>(find.byType(AppBanner)).message,
        'Only the playlist creator can change this playlist.',
      );
    });

    testWidgets(
      'writing again takes the banner away, and Save works after the backend is back',
      (tester) async {
        var serverIsBack = false;
        final backend = FakeAuthBackend();
        backend.patchPlaylistAnswer = (options) async {
          if (!serverIsBack) return _serverIsOff(options);
          return jsonAnswer(jsonEncode(_playlist(title: 'Renamed')), 200);
        };
        await _openSheet(tester, backend: backend);
        await _type(tester, title: 'Renamed');
        await _save(tester);
        expect(find.byType(AppBanner), findsOneWidget);

        await _type(tester, title: 'Renamed again');
        expect(find.byType(AppBanner), findsNothing);
        serverIsBack = true;
        await _save(tester);

        expect(_sheet, findsNothing);
        expect(backend.patchedPlaylists, hasLength(2));
      },
    );
  });
}
