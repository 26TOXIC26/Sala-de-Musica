import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/event_room.dart';
import '../../data/events_controller.dart';
import '../../data/events_repository.dart';
import 'create_room_draft.dart';
import 'create_room_draft_provider.dart';

/// Sends a room to the backend: the work of the button *Launch* of the review page.
///
/// It lives outside of the page on purpose: if the user closes the page while the
/// call is on its way, the room is still made, so the form must still be cleared and
/// the Events list must still be loaded again.
class RoomLauncher {
  RoomLauncher(this._ref);

  final Ref _ref;

  /// `POST events/` with [draft]. On success the form starts again (the room is made,
  /// so the next *Create Room* must be empty) and the Events tab loads its lists
  /// again, so the new room is in them. Gives the new event. A problem is thrown as it
  /// is, an `ApiException`, and **nothing changes**: the user can press *Launch* again.
  Future<EventRoom> launch(CreateRoomDraft draft) async {
    final event = await _ref
        .read(eventsRepositoryProvider)
        .createEvent(draft.toNewEvent());
    _ref.invalidate(eventsProvider);
    _ref.invalidate(createRoomDraftProvider);
    return event;
  }
}

/// The launcher, for a page to use (a test can give another one).
final roomLauncherProvider = Provider<RoomLauncher>(RoomLauncher.new);
