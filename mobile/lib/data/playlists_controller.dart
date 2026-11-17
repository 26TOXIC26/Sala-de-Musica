import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_controller.dart';
import 'offline_sync.dart';
import 'playlist.dart';
import 'playlists_repository.dart';

/// The playlists that the user can see: loaded the first time that somebody asks, kept in
/// memory, and loaded again by *Try again* ([reload]) and when who is logged in changes.
/// Like the events, the state is an `AsyncValue`.
class PlaylistsController extends AsyncNotifier<List<Playlist>> {
  /// How many times [build] ran (see `EventsController._builds`: an answer that comes late
  /// for the first user must not reach the second one).
  int _builds = 0;

  @override
  Future<List<Playlist>> build() {
    _builds++;
    // Only *who is logged in* matters: a renewed token must not load the playlists
    // again, but a log out and a new log in must (the private playlists of the first user
    // must never be shown to the second one).
    ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    // The phone came back to the server (bonus VI.4): the list may be a saved copy, so it is
    // read again, without a spinner.
    ref.listen(offlineSyncProvider.select((sync) => sync.epoch), (_, _) {
      unawaited(refresh());
    });
    // The address of the server can change in Settings: the repository follows.
    return ref.watch(playlistsRepositoryProvider).fetchPlaylists();
  }

  /// Reads the playlists again **without a spinner** (the phone is back online: the list on the
  /// screen may be a saved copy). When the server cannot be reached the list stays as it is.
  Future<void> refresh() async {
    final build = _builds;
    final fresh = await AsyncValue.guard(
      ref.read(playlistsRepositoryProvider).fetchPlaylists,
    );
    if (!ref.mounted || build != _builds || !fresh.hasValue) return;
    state = fresh;
  }

  /// A playlist was just made (the sheet *New playlist*): it goes first in the list, so
  /// the Library shows it without asking the backend again. When the list is not there
  /// (it is loading, or it failed), the list is loaded again, and the new playlist comes
  /// with it.
  Future<void> created(Playlist playlist) async {
    final current = state.value;
    if (current == null) {
      await reload();
      return;
    }
    state = AsyncData([
      playlist,
      for (final other in current)
        if (other.id != playlist.id) other,
    ]);
  }

  /// A playlist was changed here (a song was added or removed in the editor): the list gets
  /// the new version of it, in the same place, so the cards of the Library show the new
  /// count and length without asking the backend again. A playlist that is not in the
  /// list (or a list that is not there) is left alone.
  void changed(Playlist playlist) {
    final current = state.value;
    if (current == null || !current.any((other) => other.id == playlist.id)) {
      return;
    }
    state = AsyncData([
      for (final other in current)
        if (other.id == playlist.id) playlist else other,
    ]);
  }

  /// Loads the playlists again (the button *Try again*).
  Future<void> reload() async {
    final build = _builds;
    final repository = ref.read(playlistsRepositoryProvider);
    state = const AsyncLoading();
    final result = await AsyncValue.guard(repository.fetchPlaylists);
    // The user may have logged out while we waited.
    if (!ref.mounted || build != _builds) return;
    state = result;
  }
}

/// The playlists of the user, for a page to watch (`ref.watch(playlistsProvider)`).
/// `retry: null` as for the events: the user sees the problem at once.
final playlistsProvider =
    AsyncNotifierProvider<PlaylistsController, List<Playlist>>(
      PlaylistsController.new,
      retry: (retryCount, error) => null,
    );
