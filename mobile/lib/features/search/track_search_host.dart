import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../data/music_repository.dart';
import '../../data/player_controller.dart';
import '../../data/recent_searches.dart';
import '../../data/track.dart';
import 'track_search_view.dart';

enum AddOutcome { added, alreadyQueued }

class TrackSearchHost extends ConsumerStatefulWidget {
  const TrackSearchHost({
    super.key,
    required this.targetName,
    required this.onAdd,
    this.addedIds = const {},
    this.onGoToQueue,
    this.debounce = const Duration(milliseconds: 400),
  });

  final String targetName;

  final Future<AddOutcome> Function(Track track) onAdd;

  final Set<String> addedIds;

  final VoidCallback? onGoToQueue;

  final Duration debounce;

  @override
  ConsumerState<TrackSearchHost> createState() => _TrackSearchHostState();
}

class _TrackSearchHostState extends ConsumerState<TrackSearchHost> {
  final _box = TextEditingController();
  Timer? _timer;

  int _searches = 0;

  TrackSearchPhase _phase = TrackSearchPhase.start;

  String _query = '';
  List<Track> _tracks = const [];
  String? _problem;
  bool _banner = false;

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
      if (mounted) {
        setState(() => _notice = ApiException.from(error).message);
      }
    }
    if (mounted) setState(() => _adding.remove(track.id));
  }

  @override
  Widget build(BuildContext context) {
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
