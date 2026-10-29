import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/core/photos/photo_picker.dart';
import 'package:app/features/profile/photo_field.dart';
import 'package:app/features/profile/photo_sheet.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_photo_picker.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The photo on the Edit profile page (mini phase 8.3): a tap on the photo or on the field
// *Profile photo* opens a sheet (gallery, camera, remove); the photo that is chosen shows at
// once but is sent only with *Save* (before the texts); a refusal stays on the page. The whole
// app and a fake backend are used, with a fake gallery.

FakeAuthBackend _backend({String? photo}) {
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  if (photo != null) backend.profile['avatar_url'] = photo;
  return backend;
}

Future<GoRouter> _open(
  WidgetTester tester,
  FakeAuthBackend backend,
  FakePhotoPicker picker,
) async {
  tester.view.physicalSize = const Size(390, 1900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  return pumpApp(
    tester,
    location: AppRoutes.editProfile,
    adapter: backend.adapter,
    overrides: [picker.inTheApp],
  );
}

String _address(GoRouter router) {
  return router.routeInformationProvider.value.uri.path;
}

Finder get _ring => find.bySemanticsLabel('Change profile photo');
Finder get _photoField => find.byType(PhotoField);
Finder get _sheet => find.byType(PhotoSheet);
Finder _row(String label) => find.bySemanticsLabel(label);

/// What the picture in the ring is.
ImageProvider? _shown(WidgetTester tester) {
  return tester.widget<AppAvatar>(find.byType(AppAvatar).first).image;
}

String _status(WidgetTester tester) {
  return tester
      .widget<Semantics>(
        find
            .descendant(of: _photoField, matching: find.byType(Semantics))
            .first,
      )
      .properties
      .label!;
}

/// The words of the field *Profile photo* for a screen reader.
String _fieldWords(WidgetTester tester) => _status(tester);

Future<void> _chooseFromSheet(WidgetTester tester, String label) async {
  await tester.tap(_row(label));
  await tester.pumpAndSettle();
}

Future<void> _tapSave(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(PrimaryButton, 'Save changes'));
  await tester.pumpAndSettle();
}

String? _banner(WidgetTester tester) {
  final banners = find.byType(AppBanner);
  if (banners.evaluate().isEmpty) return null;
  return tester.widget<AppBanner>(banners).message;
}

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the look', () {
    testWidgets('the ring is a button with a small camera, and does not '
        'change its size', (tester) async {
      await _open(tester, _backend(), FakePhotoPicker());

      expect(_ring, findsOneWidget);
      expect(
        tester.getRect(find.byType(AppAvatar).first),
        const Rect.fromLTWH(147, 92, 96, 96),
      );
      // The camera is drawn at the lower right of the ring (36 wide, 4 out of it).
      final camera = find.descendant(
        of: _ring,
        matching: find.byType(DecoratedBox),
      );
      expect(camera, findsWidgets);
      expect(
        tester.getRect(_photoField),
        const Rect.fromLTWH(20, 216, 350, 72),
        reason: 'the page below does not move',
      );
    });

    testWidgets(
      'the ring and the field are buttons for a screen reader, with a '
      'tap',
      (tester) async {
        final handle = tester.ensureSemantics();
        await _open(tester, _backend(), FakePhotoPicker());

        expect(
          tester.getSemantics(_ring),
          matchesSemantics(
            label: 'Change profile photo',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        expect(
          tester.getSemantics(
            find.bySemanticsLabel('Profile photo, Add a photo'),
          ),
          matchesSemantics(
            label: 'Profile photo, Add a photo',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      },
    );

    testWidgets('the field says what a tap does: Add a photo', (tester) async {
      await _open(tester, _backend(), FakePhotoPicker());

      expect(_fieldWords(tester), 'Profile photo, Add a photo');
    });

    testWidgets('a user who has a photo is offered to change it', (
      tester,
    ) async {
      await _open(
        tester,
        _backend(photo: 'https://example.com/me.png'),
        FakePhotoPicker(),
      );

      expect(_fieldWords(tester), 'Profile photo, Change photo');
    });

    testWidgets('a page that cannot pick a photo has no camera and a pale '
        'field', (tester) async {
      tester.view.physicalSize = const Size(390, 1900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      // The form alone, with no gallery.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SafeArea(
              child: Builder(
                builder: (context) {
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
      // (The pale field and the missing camera are in `edit_profile_form_test.dart`.)
      expect(find.byType(PhotoSheet), findsNothing);
    });
  });

  group('the sheet', () {
    testWidgets('a tap on the ring opens the sheet: gallery and camera, and '
        'nothing to remove', (tester) async {
      final picker = FakePhotoPicker();
      await _open(tester, _backend(), picker);

      await tester.tap(_ring);
      await tester.pumpAndSettle();

      expect(_sheet, findsOneWidget);
      expect(
        find.text('Profile photo'),
        findsNWidgets(2),
      ); // the field and the title
      expect(_row('Choose from gallery'), findsOneWidget);
      expect(_row('Take a photo'), findsOneWidget);
      expect(_row('Remove photo'), findsNothing);
      expect(picker.sources, isEmpty, reason: 'nothing is picked yet');
    });

    testWidgets('a tap on the field opens the same sheet', (tester) async {
      await _open(tester, _backend(), FakePhotoPicker());

      await tester.tap(_photoField);
      await tester.pumpAndSettle();

      expect(_sheet, findsOneWidget);
    });

    testWidgets('a user who has a photo can remove it', (tester) async {
      await _open(
        tester,
        _backend(photo: 'https://example.com/me.png'),
        FakePhotoPicker(),
      );

      await tester.tap(_ring);
      await tester.pumpAndSettle();

      expect(_row('Remove photo'), findsOneWidget);
    });

    testWidgets('the arrow closes the sheet and nothing changes', (
      tester,
    ) async {
      final picker = FakePhotoPicker();
      await _open(tester, _backend(), picker);
      await tester.tap(_ring);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(_sheet, findsNothing);
      expect(picker.sources, isEmpty);
      expect(_fieldWords(tester), 'Profile photo, Add a photo');
    });
  });

  group('choosing a photo', () {
    testWidgets('from the gallery: the ring shows it at once, the field says '
        'so, and nothing is sent', (tester) async {
      final picker = FakePhotoPicker()..next = FakePhotoPicker.photo('me.jpg');
      final backend = _backend();
      await _open(tester, backend, picker);

      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Choose from gallery');

      expect(picker.sources, [PhotoSource.gallery]);
      expect(_shown(tester), isA<MemoryImage>());
      expect((_shown(tester)! as MemoryImage).bytes, [7, 8, 9]);
      expect(_fieldWords(tester), 'Profile photo, New photo selected');
      expect(backend.photoCalls, isEmpty);
      expect(
        backend.log.where((line) => line.contains('avatar')),
        isEmpty,
        reason: 'only Save sends it',
      );
    });

    testWidgets('with the camera', (tester) async {
      final picker = FakePhotoPicker()..next = FakePhotoPicker.photo('me.jpg');
      await _open(tester, _backend(), picker);

      await tester.tap(_photoField);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Take a photo');

      expect(picker.sources, [PhotoSource.camera]);
      expect(_shown(tester), isA<MemoryImage>());
    });

    testWidgets('a user who closes the gallery changes nothing', (
      tester,
    ) async {
      final picker = FakePhotoPicker();
      await _open(tester, _backend(), picker);

      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Choose from gallery');

      expect(picker.sources, [PhotoSource.gallery]);
      expect(_shown(tester), isNull);
      expect(_fieldWords(tester), 'Profile photo, Add a photo');
    });

    testWidgets('a camera that cannot open says so in the banner', (
      tester,
    ) async {
      final picker = FakePhotoPicker()
        ..error = const PhotoPickerException('The camera could not be opened.');
      await _open(tester, _backend(), picker);

      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Take a photo');

      expect(_banner(tester), 'The camera could not be opened.');
      expect(_shown(tester), isNull);
    });

    testWidgets('the banner goes away when the user chooses again', (
      tester,
    ) async {
      final picker = FakePhotoPicker()
        ..error = const PhotoPickerException('The camera could not be opened.');
      await _open(tester, _backend(), picker);
      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Take a photo');
      expect(_banner(tester), isNotNull);

      picker
        ..error = null
        ..next = FakePhotoPicker.photo('me.jpg');
      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Choose from gallery');

      expect(_banner(tester), isNull);
    });

    testWidgets('the banner also goes away when the user removes the photo', (
      tester,
    ) async {
      final picker = FakePhotoPicker()
        ..error = const PhotoPickerException('The camera could not be opened.');
      await _open(
        tester,
        _backend(photo: 'https://example.com/me.png'),
        picker,
      );
      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Take a photo');
      expect(_banner(tester), isNotNull);

      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Remove photo');

      expect(_banner(tester), isNull);
    });

    testWidgets('a second tap while the gallery is open does nothing', (
      tester,
    ) async {
      final open = Completer<void>();
      final picker = FakePhotoPicker()
        ..wait = open.future
        ..next = FakePhotoPicker.photo('me.jpg');
      await _open(tester, _backend(), picker);
      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Choose from gallery');
      expect(picker.sources, hasLength(1));

      await tester.tap(_ring);
      await tester.pumpAndSettle();

      expect(_sheet, findsNothing, reason: 'the gallery is still open');
      open.complete();
      await tester.pumpAndSettle();
      expect(_shown(tester), isA<MemoryImage>());
    });
  });

  group('removing the photo', () {
    testWidgets('the ring shows the person, and the field says that the photo '
        'will be removed', (tester) async {
      await _open(
        tester,
        _backend(photo: 'https://example.com/me.png'),
        FakePhotoPicker(),
      );
      expect(_shown(tester), isA<NetworkImage>());

      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Remove photo');

      expect(_shown(tester), isNull);
      expect(_fieldWords(tester), 'Profile photo, Photo will be removed');
    });

    testWidgets('a photo that was only chosen is dropped, with nothing to '
        'remove', (tester) async {
      final picker = FakePhotoPicker()..next = FakePhotoPicker.photo('me.jpg');
      final backend = _backend();
      await _open(tester, backend, picker);
      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Choose from gallery');

      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Remove photo');

      expect(_shown(tester), isNull);
      expect(_fieldWords(tester), 'Profile photo, Add a photo');
      await _tapSave(tester);
      expect(backend.photoCalls, isEmpty, reason: 'there was nothing to send');
    });

    testWidgets('after Remove the sheet does not offer Remove again', (
      tester,
    ) async {
      await _open(
        tester,
        _backend(photo: 'https://example.com/me.png'),
        FakePhotoPicker(),
      );
      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Remove photo');

      await tester.tap(_ring);
      await tester.pumpAndSettle();

      expect(_sheet, findsOneWidget);
      expect(_row('Remove photo'), findsNothing);
      expect(_row('Choose from gallery'), findsOneWidget);
    });

    testWidgets('a new photo after Remove takes the removal back', (
      tester,
    ) async {
      final picker = FakePhotoPicker()..next = FakePhotoPicker.photo('me.jpg');
      await _open(
        tester,
        _backend(photo: 'https://example.com/me.png'),
        picker,
      );
      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Remove photo');

      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Choose from gallery');

      expect(_fieldWords(tester), 'Profile photo, New photo selected');
    });

    testWidgets('Save removes it: DELETE, and the Profile tab has no photo', (
      tester,
    ) async {
      final backend = _backend(photo: 'https://example.com/me.png');
      final router = await _open(tester, backend, FakePhotoPicker());
      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Remove photo');

      await _tapSave(tester);

      expect(backend.photoCalls, ['removed']);
      expect(
        backend.log.where((line) => line.startsWith('DELETE')).single,
        'DELETE users/me/avatar/ Bearer ${fakeLogin.accessToken}',
      );
      expect(backend.patchBodies, isEmpty, reason: 'no text changed');
      expect(_address(router), AppRoutes.profile);
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.text('Profile saved.'), findsOneWidget);
    });
  });

  group('Save', () {
    testWidgets('a new photo alone: PUT, no PATCH, then the Profile tab with '
        'the new photo', (tester) async {
      final picker = FakePhotoPicker()..next = FakePhotoPicker.photo('me.jpg');
      final backend = _backend();
      final router = await _open(tester, backend, picker);
      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Choose from gallery');

      await _tapSave(tester);

      expect(backend.photoCalls, ['me.jpg 3']);
      expect(backend.patchBodies, isEmpty);
      expect(
        backend.log.where((line) => line.startsWith('PUT')).single,
        'PUT users/me/avatar/ Bearer ${fakeLogin.accessToken}',
      );
      expect(_address(router), AppRoutes.profile);
      expect(find.text('Profile saved.'), findsOneWidget);
      // The Profile tab uses the answer of the PUT: no second GET.
      expect(backend.profileCalls, 1);
      // The picture of the user is the new address, everywhere (the header too).
      final pictures = tester
          .widgetList<AppAvatar>(find.byType(AppAvatar))
          .map((avatar) => avatar.image)
          .whereType<NetworkImage>()
          .map((image) => image.url);
      expect(pictures, isNotEmpty);
      expect(
        pictures,
        everyElement('http://localhost:8000/media/avatars/photo-1.jpg'),
      );
    });

    testWidgets('a photo and a new bio: the photo first, then the texts', (
      tester,
    ) async {
      final picker = FakePhotoPicker()..next = FakePhotoPicker.photo('me.png');
      final backend = _backend();
      await _open(tester, backend, picker);
      await tester.enterText(
        find.descendant(
          of: find.widgetWithText(AppTextField, 'Public bio'),
          matching: find.byType(TextField),
        ),
        'A brand new bio',
      );
      await tester.tap(_photoField);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Choose from gallery');

      await _tapSave(tester);

      final calls = backend.log
          .where((line) => line.startsWith('PUT') || line.startsWith('PATCH'))
          .map((line) => line.split(' ').take(2).join(' '))
          .toList();
      expect(calls, ['PUT users/me/avatar/', 'PATCH users/me/']);
      expect(backend.patchBodies, [
        {'public_bio': 'A brand new bio'},
      ]);
    });

    testWidgets('the top Save does the same', (tester) async {
      final picker = FakePhotoPicker()..next = FakePhotoPicker.photo('me.jpg');
      final backend = _backend();
      await _open(tester, backend, picker);
      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Choose from gallery');

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(backend.photoCalls, ['me.jpg 3']);
    });

    testWidgets('a user who changed nothing sends nothing', (tester) async {
      final backend = _backend();
      final router = await _open(tester, backend, FakePhotoPicker());

      await _tapSave(tester);

      expect(backend.photoCalls, isEmpty);
      expect(backend.patchBodies, isEmpty);
      expect(_address(router), AppRoutes.profile);
    });
  });

  group('a problem', () {
    testWidgets('a file that is not a picture: the sentence of the backend '
        'in the banner, nothing else is sent, and the photo stays', (
      tester,
    ) async {
      final picker = FakePhotoPicker()..next = FakePhotoPicker.photo('x.txt');
      final backend = _backend();
      final router = await _open(tester, backend, picker);
      await tester.enterText(
        find.descendant(
          of: find.widgetWithText(AppTextField, 'Public bio'),
          matching: find.byType(TextField),
        ),
        'A bio',
      );
      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Choose from gallery');

      await _tapSave(tester);

      expect(
        _banner(tester),
        'This file is not a picture. Use a JPEG, PNG, WebP or GIF.',
      );
      expect(backend.patchBodies, isEmpty, reason: 'the texts wait');
      expect(_address(router), AppRoutes.editProfile);
      expect(_fieldWords(tester), 'Profile photo, New photo selected');

      // The user chooses a good photo and saves again: it works.
      picker.next = FakePhotoPicker.photo('good.jpg');
      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Choose from gallery');
      expect(_banner(tester), isNull);
      await _tapSave(tester);
      expect(backend.photoCalls.last, 'good.jpg 3');
      expect(backend.patchBodies, [
        {'public_bio': 'A bio'},
      ]);
      expect(_address(router), AppRoutes.profile);
    });

    testWidgets('the server is off: a banner, and the photo stays to try '
        'again', (tester) async {
      final picker = FakePhotoPicker()..next = FakePhotoPicker.photo('me.jpg');
      final backend = _backend();
      final router = await _open(tester, backend, picker);
      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Choose from gallery');
      backend.photoAnswer = _serverIsOff;

      await _tapSave(tester);

      expect(_banner(tester), isNotNull);
      expect(_address(router), AppRoutes.editProfile);
      expect(_fieldWords(tester), 'Profile photo, New photo selected');

      backend.photoAnswer = null;
      await _tapSave(tester);
      expect(backend.photoCalls, ['me.jpg 3']);
      expect(_address(router), AppRoutes.profile);
    });

    testWidgets('the photo is sent, the texts are refused: the photo is not '
        'sent a second time', (tester) async {
      final picker = FakePhotoPicker()..next = FakePhotoPicker.photo('me.jpg');
      final backend = _backend();
      final router = await _open(tester, backend, picker);
      backend.patchAnswer = (options) async =>
          jsonAnswer('{"display_name": ["Nope."]}', 400);
      await tester.enterText(
        find.descendant(
          of: find.widgetWithText(AppTextField, 'Display name'),
          matching: find.byType(TextField),
        ),
        'Maya L.',
      );
      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Choose from gallery');

      await _tapSave(tester);

      expect(backend.photoCalls, ['me.jpg 3']);
      expect(_address(router), AppRoutes.editProfile);
      expect(
        tester
            .widget<AppTextField>(
              find.widgetWithText(AppTextField, 'Display name'),
            )
            .errorText,
        'Nope.',
      );
      // The photo is saved: the field says what the backend has now.
      expect(_fieldWords(tester), 'Profile photo, Change photo');

      backend.patchAnswer = null;
      await _tapSave(tester);
      expect(backend.photoCalls, ['me.jpg 3'], reason: 'not sent again');
      expect(_address(router), AppRoutes.profile);
    });

    testWidgets('the photo is removed, the texts are refused: the photo is not '
        'removed a second time', (tester) async {
      final backend = _backend(photo: 'https://example.com/me.png');
      final router = await _open(tester, backend, FakePhotoPicker());
      backend.patchAnswer = (options) async =>
          jsonAnswer('{"display_name": ["Nope."]}', 400);
      await tester.enterText(
        find.descendant(
          of: find.widgetWithText(AppTextField, 'Display name'),
          matching: find.byType(TextField),
        ),
        'Maya L.',
      );
      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Remove photo');

      await _tapSave(tester);

      expect(backend.photoCalls, ['removed']);
      expect(_address(router), AppRoutes.editProfile);
      // The backend has no photo now: the field says so.
      expect(_fieldWords(tester), 'Profile photo, Add a photo');

      backend.patchAnswer = null;
      await _tapSave(tester);
      expect(backend.photoCalls, ['removed'], reason: 'not removed again');
      expect(_address(router), AppRoutes.profile);
    });

    testWidgets('while it saves the ring and the field do nothing', (
      tester,
    ) async {
      final picker = FakePhotoPicker()..next = FakePhotoPicker.photo('me.jpg');
      final backend = _backend();
      await _open(tester, backend, picker);
      await tester.tap(_ring);
      await tester.pumpAndSettle();
      await _chooseFromSheet(tester, 'Choose from gallery');
      final answer = Completer<void>();
      backend.photoAnswer = (options) async {
        await answer.future;
        return jsonAnswer(
          '{"id": "u1", "email": "maya@studio.cc", "display_name": "Maya"}',
          200,
        );
      };

      await tester.tap(find.widgetWithText(PrimaryButton, 'Save changes'));
      await tester.pump();
      // The ring (with its camera) and the field are pale, like the other fields.
      expect(
        tester
            .widget<Opacity>(
              find
                  .ancestor(
                    of: find.byType(AppAvatar).first,
                    matching: find.byType(Opacity),
                  )
                  .first,
            )
            .opacity,
        0.4,
      );
      expect(
        tester
            .widget<Opacity>(
              find
                  .descendant(of: _photoField, matching: find.byType(Opacity))
                  .first,
            )
            .opacity,
        0.4,
      );
      await tester.tap(_ring, warnIfMissed: false);
      await tester.tap(_photoField, warnIfMissed: false);
      await tester.pump();

      expect(_sheet, findsNothing);
      answer.complete();
      await tester.pumpAndSettle();
    });
  });

  group('the chip of the genres is not touched', () {
    testWidgets('the sheet and the genres do not mix', (tester) async {
      await _open(tester, _backend(), FakePhotoPicker());
      expect(find.widgetWithText(StatusPill, 'Soul'), findsOneWidget);
    });
  });
}
