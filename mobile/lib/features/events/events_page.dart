import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/router/app_routes.dart';
import '../../core/api/api_exception.dart';
import '../../core/clock/clock.dart';
import '../../core/format/distance_text.dart';
import '../../core/format/event_time_text.dart';
import '../../core/location/distance.dart';
import '../../core/location/location_service.dart';
import '../../data/event_room.dart';
import '../../data/events_controller.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/header_actions.dart';
import 'event_filter_bar.dart';
import 'events_intro.dart';
import 'events_section_header.dart';
import 'events_sections.dart';
import 'invitation_card.dart';
import 'live_near_you_card.dart';
import 'popular_event_card.dart';

/// The Events tab: the header, the title with the radar button, the search box, the
/// filter chips, and under them the sections *Live Near You*, *Your Invitations* and
/// *Popular Tonight*, 24 apart.
///
/// Figma: the frame "Music Room — Events Discovery" (`1:502`). The cast icon of the
/// header and the green dot on the picture are not drawn (the app has nothing behind
/// them yet).
///
/// The events come from the backend ([eventsProvider]): a cyan spinner while the
/// calls run, the error banner with *Try again* when they fail. Everything below is
/// filtered on the phone: the chips and the search box ([buildSections] has the
/// rules). *Nearby* (the chip, and the radar button) asks for the position **when the
/// user turns it on**, never before (plan 4.4, rule 7).
///
/// The buttons *Join Room*, *Accept* and the speaker do nothing yet: the room page
/// comes later. *Decline* hides the invitation on this phone.
class EventsPage extends ConsumerStatefulWidget {
  const EventsPage({super.key});

  @override
  ConsumerState<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends ConsumerState<EventsPage> {
  final _search = TextEditingController();

  /// The filters that are on. Figma has *Live now* on.
  final Set<EventFilter> _filters = {EventFilter.liveNow};

  /// Where the user is. It is known only while *Nearby* is on.
  GeoPoint? _position;

  /// Is the position being read now?
  bool _locating = false;

  /// The sentence of the last problem with the position, or `null`.
  String? _locationProblem;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggle(EventFilter filter) {
    if (filter == EventFilter.nearby) {
      _toggleNearby();
      return;
    }
    setState(() {
      if (!_filters.remove(filter)) _filters.add(filter);
    });
  }

  /// *Nearby* off: forget the position. *Nearby* on: ask for the position now. A
  /// problem (the user said no, the location is off...) is shown in a banner and the
  /// chip stays off.
  Future<void> _toggleNearby() async {
    if (_filters.contains(EventFilter.nearby)) {
      setState(() {
        _filters.remove(EventFilter.nearby);
        _position = null;
        _locationProblem = null;
      });
      return;
    }
    if (_locating) return;
    setState(() {
      _locating = true;
      _locationProblem = null;
    });
    try {
      final position = await ref
          .read(locationServiceProvider)
          .currentPosition();
      if (!mounted) return;
      setState(() {
        _position = position;
        _filters.add(EventFilter.nearby);
      });
    } on LocationException catch (problem) {
      if (!mounted) return;
      setState(() => _locationProblem = problem.message);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final events = ref.watch(eventsProvider);
    return SafeArea(
      // The bottom bar (see `MainShell`) is under the page: the page scrolls behind
      // it, and keeps its own space at the end of the list.
      bottom: false,
      child: Column(
        children: [
          const AppHeader(title: 'Events', trailing: HeaderActions()),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: 24 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: EventsIntro(onRadar: _toggleNearby),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: AppTextField(
                      controller: _search,
                      hintText: 'Search events, hosts, styles...',
                      leadingIconAsset: 'assets/icons/search.svg',
                      clearable: true,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(height: 16),
                  EventFilterBar(selected: _filters, onToggle: _toggle),
                  if (_locationProblem != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: AppBanner(
                        kind: AppBannerKind.error,
                        message: _locationProblem!,
                        linkLabel: 'Try again',
                        onLinkPressed: _toggleNearby,
                      ),
                    ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: events.when(
                      data: _sections,
                      loading: () => const Padding(
                        padding: EdgeInsets.only(top: 32),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.accentCyan,
                            semanticsLabel: 'Loading events',
                          ),
                        ),
                      ),
                      error: (error, stackTrace) => AppBanner(
                        kind: AppBannerKind.error,
                        message: ApiException.from(error).message,
                        linkLabel: 'Try again',
                        onLinkPressed: ref.read(eventsProvider.notifier).reload,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The sections for the events that are there.
  Widget _sections(EventsData data) {
    final now = ref.watch(clockProvider)();
    final sections = buildSections(
      data,
      EventsQuery(
        filters: _filters,
        search: _search.text,
        now: now,
        position: _position,
      ),
    );
    if (sections.isEmpty) {
      final filtering = _search.text.trim().isNotEmpty || _filters.isNotEmpty;
      return Padding(
        padding: const EdgeInsets.only(top: 32),
        child: EmptyState(
          iconAsset: 'assets/icons/search_x_40.svg',
          title: 'No events found',
          message: filtering
              ? 'Try another word, or turn a filter off.'
              : 'Nobody has made an event yet.',
        ),
      );
    }

    final live = sections.live;
    final children = <Widget>[
      if (live != null) ...[
        const EventsSectionHeader(
          title: 'Live Near You',
          leadingIconAsset: 'assets/icons/navigation_13.svg',
          label: 'Radar active',
          labelColor: AppColors.actionPrimary,
        ),
        const SizedBox(height: 8),
        LiveNearYouCard(
          distance: distanceText(sections.liveDistance!),
          title: live.title,
          hostName: live.creatorName,
          hostId: live.creatorId,
          hostAvatar: avatarImage(live.creatorAvatarUrl),
          onJoin: () => _openRoom(live),
        ),
      ],
      if (sections.invitations.isNotEmpty) ...[
        if (live != null) const SizedBox(height: 24),
        EventsSectionHeader(
          title: 'Your Invitations',
          label: '${sections.invitations.length} pending',
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < sections.invitations.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _invitation(sections.invitations[i], now),
        ],
      ],
      if (sections.popular.isNotEmpty) ...[
        if (live != null || sections.invitations.isNotEmpty)
          const SizedBox(height: 24),
        const EventsSectionHeader(title: 'Popular Tonight'),
        const SizedBox(height: 8),
        for (var i = 0; i < sections.popular.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _popular(sections.popular[i], now),
        ],
      ],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  Widget _invitation(EventRoom event, DateTime now) {
    return InvitationCard(
      inviterName: event.creatorName,
      inviterId: event.creatorId,
      inviterAvatar: avatarImage(event.creatorAvatarUrl),
      eventTitle: event.title,
      when: invitationTimeText(
        start: event.windowStart,
        end: event.windowEnd,
        now: now,
      ),
      onAccept: () {
        ref.read(eventsProvider.notifier).accept(event.id);
        _openRoom(event);
      },
      onDecline: () => ref.read(eventsProvider.notifier).decline(event.id),
      onTapRoom: () => _openRoom(event),
    );
  }

  Widget _popular(EventRoom event, DateTime now) {
    return PopularEventCard(
      isPublic: !event.isInviteOnly,
      startsIn: startsInText(
        start: event.windowStart,
        end: event.windowEnd,
        now: now,
      ),
      title: event.title,
      hostName: event.creatorName,
      hostId: event.creatorId,
      info: PopularEventInfo.queue(event.tracksCount),
      onTap: () => _openRoom(event),
    );
  }

  /// Opens the live room of [event]: its arrow comes back to this tab.
  void _openRoom(EventRoom event) {
    context.push(AppRoutes.eventRoomFor(event.id));
  }
}
