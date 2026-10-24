import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../data/music_repository.dart';
import '../../data/player_controller.dart';
import '../../data/recent_searches.dart';
import '../../data/track.dart';
import 'track_search_view.dart';

/// What happened when the user asked to add a song.
enum AddOutcome {
  /// The song is in the queue now.
  added,

  /// The backend says that the song was already in the queue (somebody added it a
  /// moment ago). The sheet shows the banner *This track is already in the queue*.
  alreadyQueued,
}

/// The live track search: it holds the box and the search, and gives a
/// `TrackSearchView` what to draw.
///
/// - The search starts when the user stops typing for [debounce] (400 ms), or at
///   once when they press the search key or tap a recent search. An empty box (or
///   only spaces) is the start: nothing is searched.
/// - While the call runs: the spinner. A problem: the error banner with *Try
///   again*. No song: *No songs found for “...”*.
/// - **An answer of an older search is dropped** (a counter, rule 16 of plan 4.4):
///   the user who types *daft* and then *daft punk* must never see the songs of
///   *daft* after those of *daft punk*.
/// - A search that found songs goes to the recent searches ([recentSearchesProvider],
///   saved on the device).
/// - *Add* calls [onAdd] (the page that opened the sheet knows where the song goes:
///   an event or a playlist). While it waits the button is pale; a problem is told
///   in a red banner at the top of the sheet (a snack bar would be hidden under it);
///   [AddOutcome.alreadyQueued] shows the warning banner.
class TrackSearchHost extends ConsumerStatefulWidget {
  const TrackSearchHost({
    super.key,
    required this.targetName,
    required this.onAdd,
    this.addedIds = const {},
    this.onGoToQueue,
    this.debounce = const Duration(milliseconds: 400),
  });

  /// The name of the event or of the playlist that gets the song.
  final String targetName;

  /// Adds a song. It throws when it fails (the sheet says the sentence of the
  /// problem).
  final Future<AddOutcome> Function(Track track) onAdd;

  /// The ids of the songs that are in the queue already.
  final Set<String> addedIds;

  /// What the link *Go to the queue* of the banner does (the page decides: close the
  /// sheet and show the queue). `null` hides the link.
  final VoidCallback? onGoToQueue;

  /// How long the user must stop typing before the search runs.
  final Duration debounce;

  @override
  ConsumerState<TrackSearchHost> createState() => _TrackSearchHostState();
}

class _TrackSearchHostState extends ConsumerState<TrackSearchHost> {
  final _box = TextEditingController();
  Timer? _timer;

  /// The number of the last search that started: an older answer is dropped.
  int _searches = 0;

  TrackSearchPhase _phase = TrackSearchPhase.start;

  /// The text that was searched last (for *No songs found for “...”* and *Try
  /// again*).
  String _query = '';
  List<Track> _tracks = const [];
  String? _problem;
  bool _banner = false;

  /// A problem of *Add* or of a preview, for the red banner at the top.
  String? _notice;
  late final Set<String> _added = {...widget.addedIds};
  final Set<String> _adding = {};

  @override
  void dispose() {
    _timer?.cancel();
    _box.dispose();
    super.dispose();
  }

  void _typed(String text) {
    _timer?.cancel();
    if (_banner || _notice != null) {
      setState(() {
        _banner = false;
        _notice = null;
      });
    }
    if (text.trim().isEmpty) {
      // The box is empty: the start again. An answer that is on its way is no longer
      // wanted.
      _searches++;
      setState(() {
        _phase = TrackSearchPhase.start;
        _query = '';
        _tracks = const [];
      });
      return;
    }
    _timer = Timer(widget.debounce, _searchNow);
  }

  void _searchNow([String? _]) {
    _timer?.cancel();
    final query = _box.text.trim();
    if (query.isEmpty) return;
    _run(query);
  }

  Future<void> _run(String query) async {
    final number = ++_searches;
    setState(() {
      _phase = TrackSearchPhase.loading;
      _query = query;
    });
    try {
      final found = await ref.read(musicRepositoryProvider).search(query);
      if (!mounted || number != _searches) return;
      // The search is kept for the next time. Saving it is not waited for, and a
      // problem of the saving (the disk is full) is not a problem of the search.
      if (found.isNotEmpty) {
        ref.read(recentSearchesProvider.notifier).add(query).ignore();
      }
      setState(() {
        _tracks = found;
        _phase = found.isEmpty
            ? TrackSearchPhase.none
            : TrackSearchPhase.results;
      });
    } catch (error) {
      if (!mounted || number != _searches) return;
      setState(() {
        _problem = ApiException.from(error).message;
        _phase = TrackSearchPhase.error;
      });
    }
  }

  /// A tap on a recent search: it goes in the box and is searched at once.
  void _useRecent(String text) {
    _box.text = text;
    _box.selection = TextSelection.collapsed(offset: text.length);
    _searchNow();
  }

  Future<void> _add(Track track) async {
    if (_adding.contains(track.id) || _added.contains(track.id)) return;
    setState(() {
      _adding.add(track.id);
      _banner = false;
      _notice = null;
    });
    try {
      final outcome = await widget.onAdd(track);
      if (!mounted) return;
      setState(() {
        _added.add(track.id);
        _banner = outcome == AddOutcome.alreadyQueued;
      });
    } catch (error) {
      // Not a snack bar: it would be drawn by the page under the sheet, hidden.
      if (mounted) {
        setState(() => _notice = ApiException.from(error).message);
      }
    }
    if (mounted) setState(() => _adding.remove(track.id));
  }

  @override
  Widget build(BuildContext context) {
    // A preview that cannot be played is told in the red banner of the sheet.
    ref.listen(playerControllerProvider.select((player) => player.problem), (
      previous,
      problem,
    ) {
      if (problem != null && mounted) setState(() => _notice = problem);
    });
    final player = ref.watch(
      playerControllerProvider.select(
        (player) => (player.track?.id, player.status),
      ),
    );
    return TrackSearchView(
      targetName: widget.targetName,
      controller: _box,
      phase: _phase,
      query: _query,
      recent: ref.watch(recentSearchesProvider),
      tracks: _tracks,
      addedIds: _added,
      addingIds: _adding,
      errorMessage: _problem,
      showQueuedBanner: _banner,
      problemMessage: _notice,
      onChanged: _typed,
      onSubmitted: _searchNow,
      onRecentTap: _useRecent,
      playingId: player.$1,
      playStatus: player.$2,
      onPlay: (track) {
        setState(() => _notice = null);
        ref.read(playerControllerProvider.notifier).toggle(track);
      },
      onAdd: _add,
      onGoToQueue: widget.onGoToQueue == null
          ? null
          : () {
              setState(() => _banner = false);
              widget.onGoToQueue!();
            },
      onRetry: () => _run(_query),
    );
  }
}
