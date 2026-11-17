import 'package:app/app/router/app_routes.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/playlists/member_row.dart';
import 'package:app/features/playlists/new_playlist_sheet.dart';
import 'package:app/features/playlists/playlist_invite_sheet.dart';
import 'package:app/features/playlists/playlist_settings_sheet.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/premium_banner.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// Free and Premium in the Playlist Editor (bonus VI.3, free vs paid). *Choosing who can edit* is
// Premium only: the switch *Only invited people can edit* and the role *Editor*. The backend refuses
// with a 403 and the code `premium_required`; the app shows the sentence with the action *Switch to
// Premium*, and when the switch worked it makes the same call again.

const _id = 'p-offer';
final _now = DateTime.utc(2026, 10, 27, 12);

const _licenseSentence =
    'Only Premium members can limit editing to invited people.';
const _editorSentence =
    'Only Premium members can make a friend an editor. A viewer can be added on the Free plan.';

/// A fake backend where the user is on the Free offer (or on Premium).
FakeAuthBackend _backend({String plan = 'FREE'}) => FakeAuthBackend()
  ..validAccess = fakeLogin.accessToken
  ..validRefresh = fakeLogin.refreshToken
  ..profile = {...sampleProfile(), 'plan': plan};

Future<void> _pump(
  WidgetTester tester,
  FakeAuthBackend backend,
  String location,
) async {
  tester.view.physicalSize = const Size(390, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await pumpApp(
    tester,
    location: location,
    adapter: backend.adapter,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
}

/// What a tap that sends something to the fake backend needs: the call, then its answer.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
}

Future<ResponseBody> _boom(RequestOptions options) async =>
    jsonAnswer('{"detail": "boom"}', 500);

Finder get _switchToPremium => find.text('Switch to Premium');

void main() {
  setUpAll(loadAppFonts);

  group('a new playlist with "Only invited people can edit"', () {
    Finder inSheet(Finder finder) =>
        find.descendant(of: find.byType(NewPlaylistSheet), matching: finder);

    Future<void> fillAndCreate(WidgetTester tester) async {
      await tester.enterText(
        find.descendant(
          of: inSheet(find.byType(AppTextField)).first,
          matching: find.byType(EditableText),
        ),
        'Locked set',
      );
      await tester.pump();
      await tester.tap(find.text('Only invited people can edit'));
      await tester.pump();
      await tester.tap(inSheet(find.text('Create playlist')));
      await _settle(tester);
    }

    Future<void> openSheet(WidgetTester tester, FakeAuthBackend backend) async {
      await _pump(tester, backend, AppRoutes.playlists);
      await tester.tap(find.text('New Playlist'));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'a Free user is told it is Premium, and it is made after the switch',
      (tester) async {
        final backend = _backend();
        await openSheet(tester, backend);

        await fillAndCreate(tester);

        // Refused: the sheet stays, with the sentence of the backend and the way out.
        expect(backend.createdPlaylists, hasLength(1));
        expect(find.byType(NewPlaylistSheet), findsOneWidget);
        expect(find.text(_licenseSentence), findsOneWidget);
        expect(_switchToPremium, findsOneWidget);
        expect(find.byType(PremiumBanner), findsOneWidget);
        expect(backend.planCalls, isEmpty);

        await tester.tap(_switchToPremium);
        await _settle(tester);

        // On Premium now, and the same playlist was sent again: it is made, and the sheet is gone.
        expect(backend.planCalls, ['PREMIUM']);
        expect(backend.profile['plan'], 'PREMIUM');
        expect(backend.createdPlaylists, hasLength(2));
        expect(backend.createdPlaylists.last['requires_license'], isTrue);
        expect(find.byType(NewPlaylistSheet), findsNothing);
        expect(find.text('Locked set'), findsWidgets);
      },
    );

    testWidgets('a Premium user makes it at once, with no banner', (
      tester,
    ) async {
      final backend = _backend(plan: 'PREMIUM');
      await openSheet(tester, backend);

      await fillAndCreate(tester);

      expect(backend.createdPlaylists, hasLength(1));
      expect(find.byType(NewPlaylistSheet), findsNothing);
      expect(backend.planCalls, isEmpty);
    });

    testWidgets('a Free user can still make an open playlist', (tester) async {
      final backend = _backend();
      await openSheet(tester, backend);
      await tester.enterText(
        find.descendant(
          of: inSheet(find.byType(AppTextField)).first,
          matching: find.byType(EditableText),
        ),
        'Open set',
      );
      await tester.pump();

      await tester.tap(inSheet(find.text('Create playlist')));
      await _settle(tester);

      expect(backend.createdPlaylists.single['requires_license'], isFalse);
      expect(find.byType(NewPlaylistSheet), findsNothing);
    });

    testWidgets('a switch that fails says why, and can be tried again', (
      tester,
    ) async {
      final backend = _backend();
      await openSheet(tester, backend);
      await fillAndCreate(tester);
      backend.planAnswer = _boom;

      await tester.tap(_switchToPremium);
      await _settle(tester);

      // Still Free, the sheet is open, and the banner is red now with the way out still there.
      expect(backend.createdPlaylists, hasLength(1));
      expect(find.byType(NewPlaylistSheet), findsOneWidget);
      expect(find.text(_licenseSentence), findsNothing);
      expect(_switchToPremium, findsOneWidget);
      expect(
        tester.widget<AppBanner>(find.byType(AppBanner)).kind,
        AppBannerKind.error,
      );

      backend.planAnswer = null;
      await tester.tap(_switchToPremium);
      await _settle(tester);

      expect(backend.createdPlaylists, hasLength(2));
      expect(find.byType(NewPlaylistSheet), findsNothing);
    });

    testWidgets('writing in the title takes the Premium banner away', (
      tester,
    ) async {
      final backend = _backend();
      await openSheet(tester, backend);
      await fillAndCreate(tester);
      expect(_switchToPremium, findsOneWidget);

      await tester.enterText(
        find.descendant(
          of: inSheet(find.byType(AppTextField)).first,
          matching: find.byType(EditableText),
        ),
        'Locked set 2',
      );
      await tester.pump();

      expect(_switchToPremium, findsNothing);
    });
  });

  group('the settings of a playlist', () {
    Finder inSheet(Finder finder) => find.descendant(
      of: find.byType(PlaylistSettingsSheet),
      matching: finder,
    );

    Future<void> openSheet(WidgetTester tester, FakeAuthBackend backend) async {
      backend.playlists = [
        samplePlaylist(
          id: _id,
          title: 'Open set',
          creatorName: 'Maya',
          isPublic: true,
          requiresLicense: false,
          myRole: 'OWNER',
          tracks: [samplePlaylistTrack()],
        ),
      ];
      await _pump(tester, backend, '/playlists/$_id');
      await tester.tap(iconNamed('sliders_14.svg'));
      await tester.pumpAndSettle();
    }

    Future<void> turnOnAndSave(WidgetTester tester) async {
      await tester.tap(find.text('Only invited people can edit'));
      await tester.pump();
      await tester.tap(inSheet(find.text('Save changes')));
      await _settle(tester);
    }

    testWidgets(
      'a Free owner who turns the license on is offered Premium, and it is saved after the switch',
      (tester) async {
        final backend = _backend();
        await openSheet(tester, backend);

        await turnOnAndSave(tester);

        expect(backend.patchedPlaylists, hasLength(1));
        expect(find.byType(PlaylistSettingsSheet), findsOneWidget);
        expect(find.text(_licenseSentence), findsOneWidget);

        await tester.tap(_switchToPremium);
        await _settle(tester);

        expect(backend.planCalls, ['PREMIUM']);
        expect(backend.patchedPlaylists, hasLength(2));
        expect(backend.patchedPlaylists.last['requires_license'], isTrue);
        expect(find.byType(PlaylistSettingsSheet), findsNothing);
      },
    );

    testWidgets('a Free owner can still change the title of a playlist', (
      tester,
    ) async {
      final backend = _backend();
      await openSheet(tester, backend);
      await tester.enterText(
        find.descendant(
          of: inSheet(find.byType(AppTextField)).first,
          matching: find.byType(EditableText),
        ),
        'Renamed set',
      );
      await tester.pump();

      await tester.tap(inSheet(find.text('Save changes')));
      await _settle(tester);

      expect(backend.patchedPlaylists.single['title'], 'Renamed set');
      expect(find.byType(PlaylistSettingsSheet), findsNothing);
      expect(backend.planCalls, isEmpty);
    });
  });

  group('inviting friends to a playlist', () {
    const friends = [('u-devon', 'Devon Vance'), ('u-elena', 'Elena Rostova')];

    FakeAuthBackend withFriends(FakeAuthBackend backend) {
      final me = '${backend.profile['id']}';
      return backend
        ..friendships = [
          for (var i = 0; i < friends.length; i++)
            friendshipRow(
              id: 'f-$i',
              senderId: me,
              senderName: 'Maya Lin',
              receiverId: friends[i].$1,
              receiverName: friends[i].$2,
            ),
        ]
        ..playlists = [
          samplePlaylist(
            id: _id,
            title: 'Late Night Synthesis',
            creator: me,
            creatorName: 'Maya Lin',
            isPublic: false,
            requiresLicense: false,
            myRole: 'OWNER',
            members: 1,
            tracks: [samplePlaylistTrack()],
          ),
        ]
        ..playlistMembers = {
          _id: [
            samplePlaylistMember(
              id: 'row-me',
              user: me,
              userName: 'Maya Lin',
              role: 'OWNER',
            ),
          ],
        };
    }

    Future<void> openSheet(WidgetTester tester, FakeAuthBackend backend) async {
      await _pump(tester, withFriends(backend), '/playlists/$_id/members');
      await tester.tap(find.text('Invite a friend'));
      await tester.pumpAndSettle();
    }

    final addButton = find.descendant(
      of: find.byType(PlaylistInviteHost),
      matching: find.byType(PrimaryButton),
    );

    Future<void> add(WidgetTester tester, String name) async {
      await tester.tap(find.text(name));
      await tester.pump();
      await tester.tap(addButton);
      await _settle(tester);
    }

    testWidgets(
      'making a friend an Editor is Premium: the banner, then the friend is added after the switch',
      (tester) async {
        final backend = _backend();
        await openSheet(tester, backend);

        // The role of the sheet is *Editor* at first.
        await add(tester, 'Devon Vance');

        expect(backend.invitedMembers, hasLength(1));
        expect(find.byType(PlaylistInviteHost), findsOneWidget);
        expect(find.text(_editorSentence), findsOneWidget);
        expect(find.byType(PremiumBanner), findsOneWidget);

        await tester.tap(_switchToPremium);
        await _settle(tester);

        expect(backend.planCalls, ['PREMIUM']);
        expect(backend.invitedMembers, hasLength(2));
        expect(backend.invitedMembers.last['role'], 'EDITOR');
        expect(backend.invitedMembers.last['user_id'], 'u-devon');
        // The sheet closed and the page says it.
        expect(find.byType(PlaylistInviteHost), findsNothing);
        expect(find.text('Added 1 collaborator.'), findsOneWidget);
      },
    );

    testWidgets('a Viewer is free: no banner, the friend is added', (
      tester,
    ) async {
      final backend = _backend();
      await openSheet(tester, backend);
      await tester.tap(find.text('Viewer'));
      await tester.pump();

      await add(tester, 'Devon Vance');

      expect(backend.invitedMembers.single['role'], 'VIEWER');
      expect(find.byType(PlaylistInviteHost), findsNothing);
      expect(find.text('Added 1 collaborator.'), findsOneWidget);
      expect(backend.planCalls, isEmpty);
    });

    testWidgets('changing the role to Viewer takes the Premium banner away', (
      tester,
    ) async {
      final backend = _backend();
      await openSheet(tester, backend);
      await add(tester, 'Devon Vance');
      expect(_switchToPremium, findsOneWidget);

      await tester.tap(find.text('Viewer'));
      await tester.pump();

      expect(_switchToPremium, findsNothing);
    });

    testWidgets('a Premium user adds an Editor at once', (tester) async {
      final backend = _backend(plan: 'PREMIUM');
      await openSheet(tester, backend);

      await add(tester, 'Elena Rostova');

      expect(backend.invitedMembers.single['role'], 'EDITOR');
      expect(find.byType(PlaylistInviteHost), findsNothing);
      expect(backend.planCalls, isEmpty);
    });
  });

  group('the roles on the Members page', () {
    FakeAuthBackend withViewer(FakeAuthBackend backend) {
      final me = '${backend.profile['id']}';
      return backend
        ..playlists = [
          samplePlaylist(
            id: _id,
            title: 'Late Night Synthesis',
            creator: me,
            creatorName: 'Maya Lin',
            isPublic: false,
            requiresLicense: true,
            myRole: 'OWNER',
            members: 2,
            tracks: [samplePlaylistTrack()],
          ),
        ]
        ..playlistMembers = {
          _id: [
            samplePlaylistMember(
              id: 'row-me',
              user: me,
              userName: 'Maya Lin',
              role: 'OWNER',
            ),
            samplePlaylistMember(
              id: 'row-devon',
              user: 'u-devon',
              userName: 'Devon Vance',
              role: 'VIEWER',
            ),
          ],
        };
    }

    Future<void> makeEditor(WidgetTester tester) async {
      final row = find.ancestor(
        of: find.textContaining('Devon Vance'),
        matching: find.byType(MemberRow),
      );
      await tester.tap(
        find.descendant(of: row, matching: iconNamed('ellipsis_16.svg')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Make editor'));
      await _settle(tester);
    }

    testWidgets(
      'making a viewer an Editor is Premium: the banner, then the role changes after the switch',
      (tester) async {
        final backend = withViewer(_backend());
        await _pump(tester, backend, '/playlists/$_id/members');

        await makeEditor(tester);

        expect(backend.changedRoles, hasLength(1));
        expect(find.text(_editorSentence), findsOneWidget);
        expect(find.text('Viewer'), findsOneWidget);

        await tester.tap(_switchToPremium);
        await _settle(tester);

        expect(backend.planCalls, ['PREMIUM']);
        expect(backend.changedRoles, hasLength(2));
        expect(backend.changedRoles.last['role'], 'EDITOR');
        expect(find.text('Editor'), findsOneWidget);
        expect(_switchToPremium, findsNothing);
      },
    );

    testWidgets('a Premium owner changes the role at once', (tester) async {
      final backend = withViewer(_backend(plan: 'PREMIUM'));
      await _pump(tester, backend, '/playlists/$_id/members');

      await makeEditor(tester);

      expect(backend.changedRoles, hasLength(1));
      expect(find.text('Editor'), findsOneWidget);
      expect(backend.planCalls, isEmpty);
    });
  });
}
