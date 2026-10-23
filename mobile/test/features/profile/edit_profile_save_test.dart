import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/features/profile/add_genre_sheet.dart';
import 'package:app/features/profile/edit_profile_page.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/features/settings/settings_page.dart';
import 'package:app/features/welcome/welcome_page.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// What the Edit profile page does with the backend (mini phase 2.10): it checks
// the two fields that have a rule, sends only what changed (`PATCH users/me/`),
// shows the answer of the backend (a message under a field, or a banner), and
// opens the Profile tab with the new profile. The places of everything are in
// `edit_profile_form_test.dart`; the whole app and a fake backend are used here,
// so the call, the screens and the router are the real ones.

/// A fake backend that knows the login of the tests. Its profile is the Figma
/// sample: Maya Lin, with 4 genres (Soul, Neo-Psychedelia, Japanese City Pop and
/// Deep House) and no picture.
FakeAuthBackend _backend() {
  return FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
}

/// Opens the Edit profile page (a window tall enough to show the whole form).
Future<GoRouter> _open(WidgetTester tester, FakeAuthBackend backend) async {
  tester.view.physicalSize = const Size(390, 1900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  return pumpApp(
    tester,
    location: AppRoutes.editProfile,
    adapter: backend.adapter,
  );
}

String _address(GoRouter router) {
  return router.routeInformationProvider.value.uri.path;
}

/// The field with this label (the whole box, label included).
Finder _field(String label) => find.widgetWithText(AppTextField, label);

/// The text input inside it.
Finder _input(String label) {
  return find.descendant(of: _field(label), matching: find.byType(TextField));
}

String _textIn(WidgetTester tester, String label) {
  return tester.widget<TextField>(_input(label)).controller!.text;
}

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.enterText(_input(label), text);
  await tester.pump();
}

/// The message under a field, or `null`.
String? _messageOf(WidgetTester tester, String label) {
  return tester.widget<AppTextField>(_field(label)).errorText;
}

Finder get _bigButton => find.widgetWithText(PrimaryButton, 'Save changes');
Finder get _topSave => find.byType(TopBarTextAction);

Future<void> _tapBig(WidgetTester tester) async {
  await tester.tap(_bigButton);
  await tester.pumpAndSettle();
}

Future<void> _tapTop(WidgetTester tester) async {
  await tester.tap(_topSave);
  await tester.pumpAndSettle();
}

/// A chip of a genre (with an "x", or a suggestion).
Finder _chip(String name) => find.widgetWithText(StatusPill, name);

/// The message of the error banner of the bar, or `null`.
String? _banner(WidgetTester tester) {
  final banners = find.byType(AppBanner);
  if (banners.evaluate().isEmpty) return null;
  return tester.widget<AppBanner>(banners).message;
}

/// The server is off: the call cannot be made.
Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('a good save', () {
    testWidgets('the bio changes: only the bio is sent, the Profile tab shows '
        'it, and says that the profile is saved', (tester) async {
      final backend = _backend();
      final router = await _open(tester, backend);

      await _type(tester, 'Public bio', 'A brand new bio');
      await _tapBig(tester);

      expect(backend.patchBodies, [
        {'public_bio': 'A brand new bio'},
      ]);
      expect(
        backend.log.where((line) => line.startsWith('PATCH')).single,
        'PATCH users/me/ Bearer ${fakeLogin.accessToken}',
      );
      expect(_address(router), AppRoutes.profile);
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.text('A brand new bio'), findsOneWidget);
      expect(find.text('Profile saved.'), findsOneWidget);
      // The Profile tab uses the answer of the PATCH: no second GET.
      expect(backend.profileCalls, 1);
    });

    testWidgets('the message goes away by itself', (tester) async {
      final backend = _backend();
      await _open(tester, backend);
      await _type(tester, 'Public bio', 'x');
      await _tapBig(tester);
      expect(find.text('Profile saved.'), findsOneWidget);

      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      expect(find.text('Profile saved.'), findsNothing);
    });

    testWidgets('the Save of the top bar does the same', (tester) async {
      final backend = _backend();
      final router = await _open(tester, backend);

      await _type(tester, 'Public bio', 'From the top bar');
      await _tapTop(tester);

      expect(backend.patchBodies, [
        {'public_bio': 'From the top bar'},
      ]);
      expect(_address(router), AppRoutes.profile);
      expect(find.text('From the top bar'), findsOneWidget);
      expect(find.text('Profile saved.'), findsOneWidget);
    });

    testWidgets('every field that changed is sent, in one call, and the others '
        'are not', (tester) async {
      final backend = _backend();
      await _open(tester, backend);

      await _type(tester, 'Display name', 'Maya L.');
      await _type(tester, 'Avatar link', 'https://example.com/me.png');
      await _type(tester, 'Public bio', 'New public');
      await _type(tester, 'Friends-only bio', 'New friends');
      await _type(tester, 'Private notes', 'New notes');
      await tester.tap(_chip('Soul'));
      await tester.pump();
      await _tapBig(tester);

      expect(backend.patchBodies, hasLength(1));
      expect(backend.patchBodies.single, {
        'display_name': 'Maya L.',
        'avatar_url': 'https://example.com/me.png',
        'public_bio': 'New public',
        'friends_only_bio': 'New friends',
        'private_notes': 'New notes',
        'music_preferences': [
          'Neo-Psychedelia',
          'Japanese City Pop',
          'Deep House',
        ],
      });
    });

    testWidgets(
      'only one field changed: only that field is sent (a change that '
      'another phone made is not undone)',
      (tester) async {
        final backend = _backend();
        await _open(tester, backend);

        await _type(tester, 'Private notes', 'Just the notes');
        await _tapBig(tester);

        expect(backend.patchBodies.single.keys, ['private_notes']);
      },
    );

    testWidgets('the Profile tab shows the new name, the 3 texts and the '
        'genres', (tester) async {
      final backend = _backend();
      await _open(tester, backend);

      await _type(tester, 'Display name', 'Maya L.');
      await _type(tester, 'Friends-only bio', 'Friends see this');
      await _type(tester, 'Private notes', 'Only I see this');
      await tester.tap(_chip('Deep House'));
      await tester.pump();
      await _tapBig(tester);

      expect(find.text('Maya L.'), findsWidgets);
      expect(find.text('Friends see this'), findsOneWidget);
      expect(find.text('Only I see this'), findsOneWidget);
      expect(find.text('Deep House'), findsNothing);
      expect(find.text('Soul'), findsOneWidget);
    });

    testWidgets('the texts are sent without the spaces around them', (
      tester,
    ) async {
      final backend = _backend();
      await _open(tester, backend);

      await _type(tester, 'Display name', '  Maya L.  ');
      await _type(tester, 'Public bio', '  Hello there \n');
      await _type(tester, 'Friends-only bio', ' friends ');
      await _type(tester, 'Private notes', '\n notes ');
      await _tapBig(tester);

      expect(backend.patchBodies.single, {
        'display_name': 'Maya L.',
        'public_bio': 'Hello there',
        'friends_only_bio': 'friends',
        'private_notes': 'notes',
      });
    });

    testWidgets('a picture address is sent without the spaces around it, and '
        'the Profile shows the picture', (tester) async {
      final backend = _backend();
      await _open(tester, backend);

      await _type(tester, 'Avatar link', '  https://example.com/me.png ');
      await _tapBig(tester);

      expect(backend.patchBodies.single, {
        'avatar_url': 'https://example.com/me.png',
      });
      final header = tester.widget<AppAvatar>(
        find
            .descendant(
              of: find.byType(ProfilePage),
              matching: find.byType(AppAvatar),
            )
            .first,
      );
      expect(header.image, isA<NetworkImage>());
      expect((header.image! as NetworkImage).url, 'https://example.com/me.png');
    });

    testWidgets('a picture address that is emptied is sent as null (the user '
        'has no picture any more)', (tester) async {
      final backend = _backend()
        ..profile = {
          ...sampleProfile(),
          'avatar_url': 'https://example.com/me.png',
        };
      await _open(tester, backend);
      expect(_textIn(tester, 'Avatar link'), 'https://example.com/me.png');

      await _type(tester, 'Avatar link', '');
      await _tapBig(tester);

      expect(backend.patchBodies.single, {'avatar_url': null});
      final header = tester.widget<AppAvatar>(
        find
            .descendant(
              of: find.byType(ProfilePage),
              matching: find.byType(AppAvatar),
            )
            .first,
      );
      expect(header.image, isNull);
    });

    testWidgets('a text that is emptied is sent as an empty text', (
      tester,
    ) async {
      final backend = _backend();
      await _open(tester, backend);

      await _type(tester, 'Public bio', '');
      await _tapBig(tester);

      expect(backend.patchBodies.single, {'public_bio': ''});
      expect(find.text('No bio yet.'), findsOneWidget);
    });

    testWidgets('the email is never sent, and it cannot be typed', (
      tester,
    ) async {
      final backend = _backend();
      await _open(tester, backend);

      await tester.enterText(_input('Email'), 'hacker@x.com');
      await tester.pump();
      expect(_textIn(tester, 'Email'), 'maya@studio.cc');
      await _type(tester, 'Public bio', 'x');
      await _tapBig(tester);

      expect(backend.patchBodies.single.containsKey('email'), isFalse);
      expect(backend.profile['email'], 'maya@studio.cc');
    });
  });

  group('nothing to save', () {
    testWidgets('no change: nothing is sent, the Profile tab opens, no '
        'message', (tester) async {
      final backend = _backend();
      final router = await _open(tester, backend);

      await _tapBig(tester);

      expect(backend.patchBodies, isEmpty);
      expect(_address(router), AppRoutes.profile);
      expect(find.text('Profile saved.'), findsNothing);
    });

    testWidgets('the Save of the top bar: the same', (tester) async {
      final backend = _backend();
      final router = await _open(tester, backend);

      await _tapTop(tester);

      expect(backend.patchBodies, isEmpty);
      expect(_address(router), AppRoutes.profile);
    });

    testWidgets('a text that was changed and put back as it was is not '
        'sent', (tester) async {
      final backend = _backend();
      await _open(tester, backend);
      final original = _textIn(tester, 'Public bio');

      await _type(tester, 'Public bio', 'Something else');
      await _type(tester, 'Public bio', original);
      await _tapBig(tester);

      expect(backend.patchBodies, isEmpty);
    });

    testWidgets('a genre that was removed and added again at the same place is '
        'not a change', (tester) async {
      final backend = _backend()
        ..profile = {
          ...sampleProfile(),
          'music_preferences': ['House', 'Jazz'],
        };
      await _open(tester, backend);

      // The last one: removed, then added again from the suggestions.
      await tester.tap(_chip('Jazz'));
      await tester.pump();
      await tester.tap(_chip('Jazz'));
      await tester.pump();
      await _tapBig(tester);

      expect(backend.patchBodies, isEmpty);
    });

    testWidgets('the arrow goes to the Profile tab and drops the changes', (
      tester,
    ) async {
      final backend = _backend();
      final router = await _open(tester, backend);
      await _type(tester, 'Public bio', 'I will not save this');

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(backend.patchBodies, isEmpty);
      expect(_address(router), AppRoutes.profile);
      expect(find.text('I will not save this'), findsNothing);
    });
  });

  group('what is checked before it is sent', () {
    testWidgets('an empty name: a message under the field, nothing is sent, '
        'and the cursor goes to the field', (tester) async {
      final backend = _backend();
      final router = await _open(tester, backend);

      await _type(tester, 'Display name', '');
      // The cursor is somewhere else when the user presses Save.
      await tester.tap(_input('Public bio'));
      await tester.pump();
      expect(
        tester.widget<TextField>(_input('Display name')).focusNode!.hasFocus,
        isFalse,
      );
      await _tapBig(tester);

      expect(_messageOf(tester, 'Display name'), 'Write your name.');
      expect(backend.patchBodies, isEmpty);
      expect(_address(router), AppRoutes.editProfile);
      expect(
        tester.widget<TextField>(_input('Display name')).focusNode!.hasFocus,
        isTrue,
      );
    });

    testWidgets('the Save of the top bar checks too', (tester) async {
      final backend = _backend();
      await _open(tester, backend);

      await _type(tester, 'Display name', '   ');
      await _tapTop(tester);

      expect(_messageOf(tester, 'Display name'), 'Write your name.');
      expect(backend.patchBodies, isEmpty);
    });

    testWidgets('a name of 151 characters is too long', (tester) async {
      final backend = _backend();
      await _open(tester, backend);

      await _type(tester, 'Display name', 'x' * 151);
      await _tapBig(tester);

      expect(
        _messageOf(tester, 'Display name'),
        'Use 150 characters or fewer.',
      );
      expect(backend.patchBodies, isEmpty);
    });

    testWidgets('a picture address that is not a web address: a message, '
        'nothing is sent', (tester) async {
      final backend = _backend();
      await _open(tester, backend);

      for (final text in ['not a url', 'ftp://example.com/a.png']) {
        await _type(tester, 'Avatar link', text);
        await _tapBig(tester);

        expect(
          _messageOf(tester, 'Avatar link'),
          'Write a web address that starts with http:// or https://.',
          reason: text,
        );
      }
      expect(backend.patchBodies, isEmpty);
    });

    testWidgets('the message goes away as soon as the field is right', (
      tester,
    ) async {
      final backend = _backend();
      await _open(tester, backend);
      await _type(tester, 'Display name', '');
      await _tapBig(tester);
      expect(_messageOf(tester, 'Display name'), isNotNull);

      await _type(tester, 'Display name', 'M');

      expect(_messageOf(tester, 'Display name'), isNull);
    });

    testWidgets('a field that is wrong shows its message when the user leaves '
        'it, before any Save', (tester) async {
      final backend = _backend();
      await _open(tester, backend);

      await _type(tester, 'Display name', '');
      expect(_messageOf(tester, 'Display name'), isNull);
      await tester.tap(_input('Avatar link'));
      await tester.pump();

      expect(_messageOf(tester, 'Display name'), 'Write your name.');
    });

    testWidgets('with two fields that are wrong both show their message, and '
        'the cursor goes to the first one', (tester) async {
      final backend = _backend();
      await _open(tester, backend);

      await _type(tester, 'Display name', '');
      await _type(tester, 'Avatar link', 'nope');
      await tester.tap(_input('Public bio'));
      await tester.pump();
      await _tapBig(tester);

      expect(_messageOf(tester, 'Display name'), isNotNull);
      expect(_messageOf(tester, 'Avatar link'), isNotNull);
      expect(
        tester.widget<TextField>(_input('Avatar link')).focusNode!.hasFocus,
        isTrue,
      );
      expect(backend.patchBodies, isEmpty);
    });
  });

  group('the backend refuses', () {
    testWidgets('a field: the message of the backend is under that field, the '
        'user stays, and the text is kept', (tester) async {
      final backend = _backend()
        ..patchAnswer = (options) async =>
            jsonAnswer('{"avatar_url": ["Enter a valid URL."]}', 400);
      final router = await _open(tester, backend);

      await _type(tester, 'Avatar link', 'https://example');
      await _type(tester, 'Public bio', 'New bio');
      await _tapBig(tester);

      expect(_messageOf(tester, 'Avatar link'), 'Enter a valid URL.');
      expect(_banner(tester), isNull);
      expect(_address(router), AppRoutes.editProfile);
      expect(_textIn(tester, 'Avatar link'), 'https://example');
      expect(_textIn(tester, 'Public bio'), 'New bio');
      // The big button is not busy any more.
      expect(tester.widget<PrimaryButton>(_bigButton).isLoading, isFalse);
    });

    testWidgets('typing in the field takes the message away, and Save sends it '
        'again', (tester) async {
      final backend = _backend()
        ..patchAnswer = (options) async =>
            jsonAnswer('{"display_name": ["Not this name."]}', 400);
      await _open(tester, backend);
      await _type(tester, 'Display name', 'Maya L.');
      await _tapBig(tester);
      expect(_messageOf(tester, 'Display name'), 'Not this name.');

      await _type(tester, 'Display name', 'Maya M.');
      expect(_messageOf(tester, 'Display name'), isNull);

      backend.patchAnswer = null;
      await _tapBig(tester);

      expect(backend.patchBodies, hasLength(2));
      expect(backend.patchBodies.last, {'display_name': 'Maya M.'});
      expect(find.byType(ProfilePage), findsOneWidget);
    });

    testWidgets('the same message stays when the user presses Save again '
        'without typing (the backend says it again)', (tester) async {
      final backend = _backend()
        ..patchAnswer = (options) async =>
            jsonAnswer('{"display_name": ["Not this name."]}', 400);
      await _open(tester, backend);
      await _type(tester, 'Display name', 'Maya L.');
      await _tapBig(tester);

      await _tapBig(tester);

      expect(backend.patchBodies, hasLength(2));
      expect(_messageOf(tester, 'Display name'), 'Not this name.');
    });

    testWidgets('a refusal about no field of the form: the banner says it', (
      tester,
    ) async {
      final backend = _backend()
        ..patchAnswer = (options) async =>
            jsonAnswer('{"public_bio": ["This bio is not good."]}', 400);
      await _open(tester, backend);

      await _type(tester, 'Public bio', 'x');
      await _tapBig(tester);

      expect(_banner(tester), 'This bio is not good.');
      expect(_messageOf(tester, 'Display name'), isNull);
      expect(_messageOf(tester, 'Avatar link'), isNull);
    });

    testWidgets('the server is off: a banner above the big button, the page '
        'and the texts stay', (tester) async {
      final backend = _backend()..patchAnswer = _serverIsOff;
      final router = await _open(tester, backend);

      await _type(tester, 'Public bio', 'My text');
      await _tapBig(tester);

      expect(
        _banner(tester),
        "Can't reach the server. Check your connection and the server address.",
      );
      expect(
        tester.widget<AppBanner>(find.byType(AppBanner)).kind,
        AppBannerKind.error,
      );
      expect(_address(router), AppRoutes.editProfile);
      expect(_textIn(tester, 'Public bio'), 'My text');
      final banner = tester.getRect(find.byType(AppBanner));
      final button = tester.getRect(_bigButton);
      expect(banner.bottom, lessThan(button.top));
      expect(button.top - banner.bottom, 12);
      expect(button.bottom, 1900 - 24);
    });

    testWidgets('after the server is back, Save works and the banner is '
        'gone', (tester) async {
      final backend = _backend()..patchAnswer = _serverIsOff;
      final router = await _open(tester, backend);
      await _type(tester, 'Public bio', 'My text');
      await _tapBig(tester);
      expect(_banner(tester), isNotNull);

      backend.patchAnswer = null;
      await _tapBig(tester);

      expect(backend.patchBodies, hasLength(2));
      expect(_address(router), AppRoutes.profile);
      expect(find.text('My text'), findsOneWidget);
    });

    testWidgets('a crash of the server: the sentence of the app, not the '
        'text of the server', (tester) async {
      final backend = _backend()
        ..patchAnswer = (options) async => ResponseBody.fromString(
          '<html>Server Error (500)</html>',
          500,
          headers: {
            Headers.contentTypeHeader: ['text/html'],
          },
        );
      await _open(tester, backend);

      await _type(tester, 'Public bio', 'x');
      await _tapBig(tester);

      expect(
        _banner(tester),
        'The server has a problem. Try again in a moment.',
      );
      expect(find.textContaining('Server Error'), findsNothing);
    });

    testWidgets('the banner goes away when the user writes in a text area', (
      tester,
    ) async {
      final backend = _backend()..patchAnswer = _serverIsOff;
      await _open(tester, backend);
      await _type(tester, 'Public bio', 'x');
      await _tapBig(tester);
      expect(_banner(tester), isNotNull);

      await _type(tester, 'Private notes', 'y');

      expect(_banner(tester), isNull);
    });

    testWidgets('the banner goes away when the user writes in the name', (
      tester,
    ) async {
      final backend = _backend()..patchAnswer = _serverIsOff;
      await _open(tester, backend);
      await _type(tester, 'Public bio', 'x');
      await _tapBig(tester);

      await _type(tester, 'Display name', 'Maya Z.');

      expect(_banner(tester), isNull);
    });

    testWidgets('the banner goes away when the user taps a genre', (
      tester,
    ) async {
      final backend = _backend()..patchAnswer = _serverIsOff;
      await _open(tester, backend);
      await _type(tester, 'Public bio', 'x');
      await _tapBig(tester);

      await tester.tap(_chip('House'));
      await tester.pump();

      expect(_banner(tester), isNull);
    });

    testWidgets('the banner goes away when the user removes a genre', (
      tester,
    ) async {
      final backend = _backend()..patchAnswer = _serverIsOff;
      await _open(tester, backend);
      await _type(tester, 'Public bio', 'x');
      await _tapBig(tester);
      expect(_banner(tester), isNotNull);

      await tester.tap(_chip('Soul'));
      await tester.pump();

      expect(_banner(tester), isNull);
    });

    testWidgets('a login that is dead (the renewal is refused too) sends the '
        'user to Welcome', (tester) async {
      final backend = _backend();
      await _open(tester, backend);
      await _type(tester, 'Public bio', 'x');
      // The backend forgets the tokens: the call is refused, and so is the
      // renewal.
      backend
        ..validAccess = 'other-access'
        ..validRefresh = 'other-refresh';

      await tester.tap(_bigButton);
      // The fake backend takes a moment to refuse the renewal (a timer), so the
      // clock of the test must move.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.byType(EditProfilePage), findsNothing);
    });
  });

  group('while it saves', () {
    /// The backend answers when [answer] is completed.
    FakeAuthBackend slowBackend(Completer<void> answer) {
      final backend = _backend();
      backend.patchAnswer = (options) async {
        await answer.future;
        return jsonAnswer(
          '{"id": "u1", "email": "maya@studio.cc", "display_name": "Maya Lin", '
          '"public_bio": "Slow bio", "music_preferences": []}',
          200,
        );
      };
      return backend;
    }

    testWidgets('the big button shows a spinner, the top Save and the fields '
        'are pale', (tester) async {
      final answer = Completer<void>();
      final backend = slowBackend(answer);
      await _open(tester, backend);
      await _type(tester, 'Public bio', 'Slow bio');

      await tester.tap(_bigButton);
      await tester.pump();

      expect(tester.widget<PrimaryButton>(_bigButton).isLoading, isTrue);
      expect(
        find.descendant(
          of: find.byType(PrimaryButton),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(tester.widget<TopBarTextAction>(_topSave).onPressed, isNull);
      for (final label in [
        'Avatar link',
        'Display name',
        'Public bio',
        'Friends-only bio',
        'Private notes',
      ]) {
        expect(
          tester.widget<AppTextField>(_field(label)).enabled,
          isFalse,
          reason: label,
        );
      }

      answer.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);
    });

    testWidgets('a second tap does not send it again', (tester) async {
      final answer = Completer<void>();
      final backend = slowBackend(answer);
      await _open(tester, backend);
      await _type(tester, 'Public bio', 'Slow bio');

      await tester.tap(_bigButton);
      // The call goes through the interceptors before the fake backend hears it.
      await tester.pump(const Duration(milliseconds: 50));
      expect(backend.patchBodies, hasLength(1));
      await tester.tap(_bigButton);
      await tester.tap(_topSave);
      await tester.pump(const Duration(milliseconds: 50));

      expect(backend.patchBodies, hasLength(1));

      answer.complete();
      await tester.pumpAndSettle();
      expect(backend.patchBodies, hasLength(1));
    });

    testWidgets('two taps in the same instant (before the screen has changed) '
        'send it only once', (tester) async {
      final answer = Completer<void>();
      final backend = slowBackend(answer);
      await _open(tester, backend);
      await _type(tester, 'Public bio', 'Slow bio');

      await tester.tap(_bigButton);
      await tester.tap(_bigButton);
      await tester.pump(const Duration(milliseconds: 50));

      expect(backend.patchBodies, hasLength(1));

      answer.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('a new try takes the banner of the last problem away while it '
        'waits', (tester) async {
      final answer = Completer<void>();
      final backend = _backend()..patchAnswer = _serverIsOff;
      await _open(tester, backend);
      await _type(tester, 'Public bio', 'x');
      await _tapBig(tester);
      expect(_banner(tester), isNotNull);

      backend.patchAnswer = (options) async {
        await answer.future;
        return jsonAnswer('{"id": "u1", "email": "a@b.cc"}', 200);
      };
      await tester.tap(_bigButton);
      await tester.pump(const Duration(milliseconds: 50));

      expect(_banner(tester), isNull);
      expect(tester.widget<PrimaryButton>(_bigButton).isLoading, isTrue);

      answer.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('a new try takes the message of the backend away while it '
        'waits', (tester) async {
      final answer = Completer<void>();
      final backend = _backend()
        ..patchAnswer = (options) async =>
            jsonAnswer('{"display_name": ["Not this name."]}', 400);
      await _open(tester, backend);
      await _type(tester, 'Display name', 'Maya L.');
      await _tapBig(tester);
      expect(_messageOf(tester, 'Display name'), 'Not this name.');

      backend.patchAnswer = (options) async {
        await answer.future;
        return jsonAnswer('{"id": "u1", "email": "a@b.cc"}', 200);
      };
      await tester.tap(_bigButton);
      await tester.pump(const Duration(milliseconds: 50));

      expect(_messageOf(tester, 'Display name'), isNull);

      answer.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('the arrow, the genres and + Add genre wait', (tester) async {
      final answer = Completer<void>();
      final backend = slowBackend(answer);
      final router = await _open(tester, backend);
      await _type(tester, 'Public bio', 'Slow bio');
      await tester.tap(_bigButton);
      await tester.pump();

      await tester.tap(find.byTooltip('Back'));
      await tester.pump();
      expect(_address(router), AppRoutes.editProfile);

      final suggestion = tester.getRect(_chip('House'));
      await tester.tap(_chip('Soul'));
      await tester.tap(_chip('House'));
      await tester.pump();
      expect(_chip('Soul'), findsOneWidget);
      expect(tester.getRect(_chip('House')), suggestion);

      await tester.tap(find.text('+ Add genre'));
      await tester.pump();
      expect(find.byType(AddGenreSheet), findsNothing);

      answer.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('after a refusal everything works again', (tester) async {
      final answer = Completer<void>();
      final backend = _backend()
        ..patchAnswer = (options) async {
          await answer.future;
          return jsonAnswer('{"display_name": ["Not this name."]}', 400);
        };
      await _open(tester, backend);
      await _type(tester, 'Display name', 'Maya L.');
      await tester.tap(_bigButton);
      await tester.pump();
      answer.complete();
      await tester.pumpAndSettle();

      expect(tester.widget<PrimaryButton>(_bigButton).isLoading, isFalse);
      expect(tester.widget<TopBarTextAction>(_topSave).onPressed, isNotNull);
      expect(tester.widget<AppTextField>(_field('Public bio')).enabled, isTrue);
      await tester.tap(_chip('Soul'));
      await tester.pump();
      expect(_chip('Soul'), findsNothing);
    });

    testWidgets('a form that is gone when the answer comes does not break '
        'anything (no message, no jump)', (tester) async {
      final answer = Completer<void>();
      final backend = slowBackend(answer);
      final router = await _open(tester, backend);
      await _type(tester, 'Public bio', 'Slow bio');
      await tester.tap(_bigButton);
      await tester.pump();

      router.go(AppRoutes.settings);
      await tester.pumpAndSettle();
      answer.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.text('Profile saved.'), findsNothing);
    });
  });

  group('the genres', () {
    testWidgets('a tap on a genre removes it (and it is not suggested if it is '
        'not one of the suggestions)', (tester) async {
      final backend = _backend();
      await _open(tester, backend);

      await tester.tap(_chip('Soul'));
      await tester.pump();

      expect(_chip('Soul'), findsNothing);
    });

    testWidgets('a genre that is a suggestion comes back to the suggestions '
        'when it is removed', (tester) async {
      final backend = _backend()
        ..profile = {
          ...sampleProfile(),
          'music_preferences': ['Jazz', 'Soul'],
        };
      await _open(tester, backend);
      expect(_chip('Jazz'), findsOneWidget);
      final withX = tester.getRect(_chip('Jazz')).top;

      await tester.tap(_chip('Jazz'));
      await tester.pump();

      // It is still a chip, but now a suggestion (lower on the page, and with no
      // "x").
      expect(_chip('Jazz'), findsOneWidget);
      expect(tester.getRect(_chip('Jazz')).top, greaterThan(withX));
      expect(
        find.descendant(
          of: _chip('Jazz'),
          matching: find.byType(StatusPillIcon),
        ),
        findsNothing,
      );
    });

    testWidgets('a tap on a suggestion adds it at the end, and it leaves the '
        'suggestions', (tester) async {
      final backend = _backend();
      await _open(tester, backend);
      final inSuggestions = tester.getRect(_chip('House')).top;

      await tester.tap(_chip('House'));
      await tester.pump();

      // Now a chip with an "x", on the lines of the genres (higher on the page).
      expect(_chip('House'), findsOneWidget);
      expect(tester.getRect(_chip('House')).top, lessThan(inSuggestions));
      expect(
        find.descendant(
          of: _chip('House'),
          matching: find.byType(StatusPillIcon),
        ),
        findsOneWidget,
      );
      await _tapBig(tester);
      expect(backend.patchBodies.single['music_preferences'], [
        'Soul',
        'Neo-Psychedelia',
        'Japanese City Pop',
        'Deep House',
        'House',
      ]);
    });

    testWidgets('all the genres can be removed: an empty list is sent, and '
        'the Profile says so', (tester) async {
      final backend = _backend();
      await _open(tester, backend);

      for (final name in [
        'Soul',
        'Neo-Psychedelia',
        'Japanese City Pop',
        'Deep House',
      ]) {
        await tester.tap(_chip(name));
        await tester.pump();
      }
      await _tapBig(tester);

      expect(backend.patchBodies.single, {'music_preferences': <Object?>[]});
      expect(find.text('No genres yet.'), findsOneWidget);
    });

    testWidgets('+ Add genre opens the sheet, and a name adds a genre at the '
        'end', (tester) async {
      final backend = _backend();
      await _open(tester, backend);

      await tester.tap(find.text('+ Add genre'));
      await tester.pumpAndSettle();
      expect(find.byType(AddGenreSheet), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byType(AddGenreSheet),
          matching: find.byType(TextField),
        ),
        'Trip Hop',
      );
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: find.byType(AddGenreSheet),
          matching: find.byType(PrimaryButton),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AddGenreSheet), findsNothing);
      expect(_chip('Trip Hop'), findsOneWidget);
      await _tapBig(tester);
      expect(backend.patchBodies.single['music_preferences'], [
        'Soul',
        'Neo-Psychedelia',
        'Japanese City Pop',
        'Deep House',
        'Trip Hop',
      ]);
      expect(find.text('Trip Hop'), findsOneWidget);
    });

    testWidgets('the sheet knows the genres of the page, the new ones too', (
      tester,
    ) async {
      final backend = _backend();
      await _open(tester, backend);
      await tester.tap(_chip('House'));
      await tester.pump();

      await tester.tap(find.text('+ Add genre'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AddGenreSheet),
          matching: find.byType(TextField),
        ),
        'house',
      );
      await tester.pump();

      expect(find.text('You already have this genre.'), findsOneWidget);
    });

    testWidgets('closing the sheet adds nothing', (tester) async {
      final backend = _backend();
      await _open(tester, backend);

      await tester.tap(find.text('+ Add genre'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await _tapBig(tester);

      expect(backend.patchBodies, isEmpty);
    });
  });
}
