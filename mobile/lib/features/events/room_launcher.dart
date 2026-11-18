import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/event_room.dart';
import '../../data/events_controller.dart';
import '../../data/events_repository.dart';
import 'create_room_draft.dart';
import 'create_room_draft_provider.dart';

class RoomLauncher {
  RoomLauncher(this._ref);

  final Ref _ref;

  Future<EventRoom> launch(CreateRoomDraft draft) async {
    final event = await _ref
        .read(eventsRepositoryProvider)
        .createEvent(draft.toNewEvent());
    _ref.invalidate(eventsProvider);
    _ref.invalidate(createRoomDraftProvider);
    return event;
  }
}

final roomLauncherProvider = Provider<RoomLauncher>(RoomLauncher.new);
