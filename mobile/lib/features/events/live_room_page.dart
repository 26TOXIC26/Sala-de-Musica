import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import 'live_room_data.dart';
import 'live_room_header.dart';
import 'live_room_now_card.dart';
import 'live_room_queue.dart';
import 'live_room_suggest_button.dart';
import 'live_room_top_bar.dart';

/// The live room of one event (`/events/<id>`): the name of the room, the song with the
/// most votes, the button *Suggest a track*, and the queue with the vote buttons.
///
/// Figma: "Live Room Session & Live Voting" (`1:1355`), 390 wide. It scrolls **under** the
/// frosted [LiveRoomTopBar] (64 high): the content starts under it, the header and the
/// two big blocks have 20 on the sides, the blocks are 16 and 24 apart, and the page ends
/// with 32. It is not a tab (no bottom bar).
///
/// **This is the look only.** The page shows [LiveRoomData.sample] (the room of the
/// Figma frame) whatever the id: mini phase 4.14 loads the real room and its queue, 4.15
/// makes the vote buttons work, 4.17 the button *Suggest a track*, 4.16 brings the
/// changes in real time, and 4.19 plays the song.
///
/// **Not drawn, because the backend has nothing for them:** the toast *Julian just voted
/// for Borderline*, the number of listeners (*34 listening*) and the button with their
/// faces, the second host, the badge *ON AIR*, the button *Suggest Skip 2/5*, *LIVE
/// SYNC*, the lines *+3 votes in last 2m* and *Queued by*, and the note *Dynamic Rooftop
/// Crossfade*.
class LiveRoomPage extends StatelessWidget {
  const LiveRoomPage({super.key, required this.eventId});

  /// The id of the event.
  final String eventId;

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.events);
    }
  }

  @override
  Widget build(BuildContext context) {
    const room = LiveRoomData.sample;
    final top = room.top;
    final inset = MediaQuery.paddingOf(context);
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              // 64 for the bar (and the notch), then a little air; 32 at the end.
              padding: EdgeInsets.only(
                top: 64 + inset.top + 16,
                bottom: 32 + inset.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: LiveRoomHeader(
                      chipLabel: room.statusLabel,
                      title: room.title,
                      hostName: room.hostName,
                      isPublic: room.isPublic,
                      votingLabel: room.votingLabel,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (top != null) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: LiveRoomNowCard(
                        title: top.title,
                        artist: top.artist,
                        cover: top.cover,
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: LiveRoomSuggestButton(),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const LiveRoomQueueHeading(),
                        const SizedBox(height: 12),
                        for (var i = 0; i < room.queue.length; i++) ...[
                          if (i > 0) const SizedBox(height: 8),
                          LiveRoomTrackRow(rank: i + 1, track: room.queue[i]),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LiveRoomTopBar(onBack: () => _back(context)),
          ),
        ],
      ),
    );
  }
}
