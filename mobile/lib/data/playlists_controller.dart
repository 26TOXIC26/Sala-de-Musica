import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_controller.dart';
import 'offline_sync.dart';
import 'playlist.dart';
import 'playlists_repository.dart';

class PlaylistsController extends AsyncNotifier<List<Playlist>> {
  int _builds = 0;

  @override
  Future<List<Playlist>> build() {
    _builds++;
    ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    ref.listen(offlineSyncProvider.select((sync) => sync.epoch), (_, _) {
      unawaited(refresh());
    });
    return ref.watch(playlistsRepositoryProvider).fetchPlaylists();
  }

  Future<void> refresh() async {
    final build = _builds;
    final fresh = await AsyncValue.guard(
      ref.read(playlistsRepositoryProvider).fetchPlaylists,
    );
    if (!ref.mounted || build != _builds || !fresh.hasValue) return;
    state = fresh;
  }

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

  Future<void> reload() async {
    final build = _builds;
    final repository = ref.read(playlistsRepositoryProvider);
    state = const AsyncLoading();
    final result = await AsyncValue.guard(repository.fetchPlaylists);
    if (!ref.mounted || build != _builds) return;
    state = result;
  }
}

final playlistsProvider =
    AsyncNotifierProvider<PlaylistsController, List<Playlist>>(
      PlaylistsController.new,
      retry: (retryCount, error) => null,
    );
