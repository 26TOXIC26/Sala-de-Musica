import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/playlists/new_playlist_sheet.dart';
import 'package:app/features/playlists/playlist_invite_sheet.dart';
import 'package:app/features/playlists/playlist_settings_sheet.dart';
import 'package:app/features/playlists/remove_track_sheet.dart';
import 'package:app/shared/widgets/app_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The sheets of the Playlists tab on a computer and on a phone held sideways (bonus VI.1):
// `showAppBottomSheet` shows them as a window in the middle of a big screen, and as a low
// sheet that scrolls as a whole on a low window. Nothing overflows, and the main button of
// each sheet can be reached.

const _id = 'p-sheets';
final _now = DateTime.utc(2026, 10, 27, 12);

Future<void> _open(WidgetTester tester, Size window, String location) async {
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  backend
    ..playlists = [
      samplePlaylist(
        id: _id,
        title: 'My Crate',
        creator: '${backend.profile['id']}',
        creatorName: 'Maya',
        myRole: 'OWNER',
      ),
    ]
    ..playlistMembers = {
      _id: [
        samplePlaylistMember(
          id: 'r1',
          user: '${backend.profile['id']}',
          userName: 'Maya',
        ),
      ],
    };
  await pumpApp(
    tester,
    location: location,
    adapter: backend.adapter,
    window: window,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
}

/// Taps [finder] and lets the sheet (or the window) come in.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The four sheets: where each one opens, what opens it, its widget, and the words of its
/// main button.
final _sheets = <String, (String, Finder Function(), Type, String)>{
  'New playlist': (
    AppRoutes.playlists,
    () => find.text('New Playlist'),
    NewPlaylistSheet,
    'Create playlist',
  ),
  'Playlist settings': (
    '/playlists/$_id',
    () => find.bySemanticsLabel('Playlist settings'),
    PlaylistSettingsSheet,
    'Save changes',
  ),
  'Remove song': (
    '/playlists/$_id',
    () => find.bySemanticsLabel('More options for Resonance'),
    RemoveTrackSheet,
    'Remove from playlist',
  ),
  'Invite friends': (
    '/playlists/$_id/members',
    () => find.text('Invite a friend'),
    PlaylistInviteHost,
    'Add collaborators',
  ),
};

void main() {
  setUpAll(loadAppFonts);

  for (final entry in _sheets.entries) {
    final (location, opener, type, action) = entry.value;
    final button = find.descendant(
      of: find.byType(AppBottomSheet),
      matching: find.text(action),
    );

    testWidgets('${entry.key} on a computer (1440 x 900): a window in the '
        'middle, at most ${AppLayout.dialogMaxWidth.round()} wide', (
      tester,
    ) async {
      await _open(tester, const Size(1440, 900), location);

      await _tap(tester, opener());

      expect(tester.takeException(), isNull);
      expect(find.byType(type), findsOneWidget);
      expect(find.byType(AppSheetDialog), findsOneWidget);
      final sheet = tester.getRect(find.byType(AppBottomSheet));
      expect(sheet.width, lessThanOrEqualTo(AppLayout.dialogMaxWidth));
      expect(sheet.center.dx, closeTo(1440 / 2, 0.5));
      expect(sheet.top, greaterThanOrEqualTo(24));
      expect(sheet.bottom, lessThanOrEqualTo(900 - 24));
      // The window is as high as its content: the button is in it.
      expect(tester.getRect(button).bottom, lessThan(sheet.bottom));
    });

    testWidgets('${entry.key} on a phone held sideways (844 x 390): a low '
        'sheet; its button can be reached', (tester) async {
      await _open(tester, const Size(844, 390), location);

      await _tap(tester, opener());

      expect(tester.takeException(), isNull);
      expect(find.byType(type), findsOneWidget);
      expect(find.byType(AppSheetDialog), findsNothing);
      expect(find.byType(BottomSheet), findsOneWidget);
      // The whole sheet scrolls: the button comes into sight.
      await tester.scrollUntilVisible(
        button,
        100,
        scrollable: find
            .descendant(
              of: find.byType(AppBottomSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(tester.getRect(button).bottom, lessThanOrEqualTo(390));
      expect(tester.takeException(), isNull);
    });
  }
}
