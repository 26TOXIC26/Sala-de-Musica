import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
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
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/responsive_layout.dart';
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
///
/// **A wide page** (a tablet, a computer, a phone held sideways: [WindowSize.medium] and
/// more, bonus VI.1) keeps the same parts in a column in the middle, at most
/// [AppLayout.wideMaxWidth] wide, and uses the room:
/// - the search box goes in the line of the title when there is room for it;
/// - the chips stand in a line, from the left (nothing to scroll);
/// - *Live Near You* lies down (see [LiveNearYouCard]) and, on a big screen, *Your
///   Invitations* stand beside it;
/// - the cards of the invitations and of *Popular Tonight* go in columns
///   ([ResponsiveGrid]): two on a tablet, three on a computer.
///
/// The button *Create Room* floats over the list, at the bottom right: it opens the
/// Create Room page ([AppRoutes.createRoom]), like the tile of Home.
///
/// The page decides from its own width (inside the tabs the side bar takes a part of the
/// window), never from the window. A phone keeps the Figma frame.
class EventsPage extends ConsumerStatefulWidget {
  const EventsPage({super.key});

  /// The narrowest that a card of a column gets: two cards stand side by side in the
  /// 616 pixels of a tablet held upright, three on a computer.
  static const double cardMinWidth = 296;

  /// The narrowest content that puts *Your Invitations* beside *Live Near You* (the
  /// live card then still gets the [LiveNearYouCard.wideMinWidth] that it needs to lie
  /// down). Narrower, the invitations come under it.
  static const double bandMinWidth = 1024;

  /// The shares of the width of *Live Near You* and of *Your Invitations* side by side.
  static const int liveFlex = 3;
  static const int invitationsFlex = 2;

  /// The widest that the search box gets in the line of the title, and the narrowest:
  /// with less room it goes under the title, as on a phone.
  static const double searchMaxWidth = 400;
  static const double searchMinWidth = 300;

  /// The space between two sections on a wide page (24 on a phone).
  static const double wideSectionGap = 32;

  /// The button *Create Room*: it floats over the list at the bottom right (on the right
  /// edge of the content), 16 above the bottom bar (or the mini player). The list keeps
  /// the room of the button (52 high and 16 of air) at its end, so its last card is
  /// never under it.
  static const double createButtonWidth = 188;
  static const double createButtonGap = 16;
  static const double createButtonRoom = 52 + createButtonGap;

  @override
  ConsumerState<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends ConsumerState<EventsPage> {
  final _search = TextEditingController();

  /// The search box moves into the line of the title when the page gets wide (a phone
  /// turned sideways): this key keeps the same box, so the keyboard stays open.
  final _searchKey = GlobalKey();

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
    final now = ref.watch(clockProvider)();
    return SafeArea(
      // The bottom bar (see `MainShell`) is under the page: the page scrolls behind
      // it, and keeps its own space at the end of the list.
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final wide = !WindowSize.forWidth(width).isCompact;
          // A phone: 20 on the sides (Figma). Wider: the content in the middle, at
          // most wideMaxWidth wide; the list still scrolls from edge to edge.
          final side = wide
              ? AppLayout.sideInset(width, maxWidth: AppLayout.wideMaxWidth)
              : 20.0;
          final searchWidth = wide
              ? _searchWidthInTitle(width - 2 * side)
              : null;
          final bottom = MediaQuery.paddingOf(context).bottom;
          return Stack(
            fit: StackFit.expand,
            children: [
              Column(
                children: [
                  AppHeader(
                    title: 'Events',
                    trailing: const HeaderActions(),
                    contentMaxWidth: wide ? AppLayout.wideMaxWidth : null,
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      // 24 at the end of the list, and the room of the button *Create Room*
                      // that floats over it.
                      padding: EdgeInsets.only(
                        bottom: 24 + EventsPage.createButtonRoom + bottom,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: side),
                            child: EventsIntro(
                              onRadar: _toggleNearby,
                              search: searchWidth == null
                                  ? null
                                  : SizedBox(
                                      width: searchWidth,
                                      child: _searchBox(),
                                    ),
                            ),
                          ),
                          if (searchWidth == null) ...[
                            const SizedBox(height: 16),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: side),
                              child: _searchBox(),
                            ),
                          ],
                          const SizedBox(height: 16),
                          EventFilterBar(
                            selected: _filters,
                            onToggle: _toggle,
                            padding: side,
                          ),
                          if (_locationProblem != null)
                            Padding(
                              padding: EdgeInsets.fromLTRB(side, 16, side, 0),
                              child: AppBanner(
                                kind: AppBannerKind.error,
                                message: _locationProblem!,
                                linkLabel: 'Try again',
                                onLinkPressed: _toggleNearby,
                              ),
                            ),
                          const SizedBox(height: 24),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: side),
                            child: events.when(
                              data: (data) => _sections(data, now, wide: wide),
                              loading: () => const Padding(
                                padding: EdgeInsets.only(top: 32),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.accentCyan,
                                    semanticsLabel: 'Loading events',
                                  ),
                                ),
                              ),
                              error: (error, stackTrace) => _loadProblem(
                                ApiException.from(error).message,
                                wide: wide,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                right: side,
                bottom: EventsPage.createButtonGap + bottom,
                child: SizedBox(
                  width: EventsPage.createButtonWidth,
                  child: PrimaryButton(
                    label: 'Create Room',
                    iconAsset: 'assets/icons/circle_plus_15.svg',
                    onPressed: () => context.push(AppRoutes.createRoom),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// The banner that says why the events did not come. On a [wide] page it is a short
  /// sentence: it stays in the middle, as wide as a form, like the spinner and the
  /// empty state (a phone: from side to side).
  Widget _loadProblem(String message, {required bool wide}) {
    final banner = AppBanner(
      kind: AppBannerKind.error,
      message: message,
      linkLabel: 'Try again',
      onLinkPressed: ref.read(eventsProvider.notifier).reload,
    );
    if (!wide) return banner;
    return ContentWidth(maxWidth: AppLayout.formMaxWidth, child: banner);
  }

  /// The width of the search box in the line of the title, for a content [width]
  /// pixels wide, or `null` when the line has no room for it (it then goes under the
  /// title, as on a phone). The texts of the title keep their whole width.
  static double? _searchWidthInTitle(double width) {
    final room =
        width -
        EventsIntro.textsMaxWidth -
        EventsIntro.searchGapBefore -
        EventsIntro.searchGapAfter -
        EventsIntro.radarSize;
    if (room < EventsPage.searchMinWidth) return null;
    return room < EventsPage.searchMaxWidth ? room : EventsPage.searchMaxWidth;
  }

  Widget _searchBox() {
    return AppTextField(
      key: _searchKey,
      controller: _search,
      hintText: 'Search events, hosts, styles...',
      leadingIconAsset: 'assets/icons/search.svg',
      clearable: true,
      textInputAction: TextInputAction.search,
      onChanged: (_) => setState(() {}),
    );
  }

  /// The sections for the events that are there at [now]: the Figma list on a
  /// phone, the columns of [_wideSections] on a [wide] page.
  Widget _sections(EventsData data, DateTime now, {required bool wide}) {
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

    if (wide) return _wideSections(sections, now);

    final live = sections.live;
    final children = <Widget>[
      if (live != null) ...[
        _liveHeader,
        const SizedBox(height: 8),
        _liveCard(live, sections.liveDistance!),
      ],
      if (sections.invitations.isNotEmpty) ...[
        if (live != null) const SizedBox(height: 24),
        _invitationsHeader(sections.invitations.length),
        const SizedBox(height: 8),
        for (var i = 0; i < sections.invitations.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _invitation(sections.invitations[i], now),
        ],
      ],
      if (sections.popular.isNotEmpty) ...[
        if (live != null || sections.invitations.isNotEmpty)
          const SizedBox(height: 24),
        _popularHeader,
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

  /// The sections of a wide page: *Live Near You* and *Your Invitations* side by side
  /// when the content is [EventsPage.bandMinWidth] wide (one under the other when it
  /// is narrower), then *Popular Tonight*. The cards of a section go in columns.
  Widget _wideSections(EventsSections sections, DateTime now) {
    final live = sections.live;
    final liveSection = live == null
        ? null
        : _section(_liveHeader, _liveCard(live, sections.liveDistance!));
    final invitationsSection = sections.invitations.isEmpty
        ? null
        : _section(
            _invitationsHeader(sections.invitations.length),
            ResponsiveGrid(
              minItemWidth: EventsPage.cardMinWidth,
              children: [
                for (final event in sections.invitations)
                  _invitation(event, now),
              ],
            ),
          );
    final Widget? top = liveSection != null && invitationsSection != null
        ? TwoPane(
            start: liveSection,
            end: invitationsSection,
            breakpoint: EventsPage.bandMinWidth,
            startFlex: EventsPage.liveFlex,
            endFlex: EventsPage.invitationsFlex,
            stackedGap: EventsPage.wideSectionGap,
          )
        : liveSection ?? invitationsSection;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?top,
        if (sections.popular.isNotEmpty) ...[
          if (top != null) const SizedBox(height: EventsPage.wideSectionGap),
          _section(
            _popularHeader,
            ResponsiveGrid(
              minItemWidth: EventsPage.cardMinWidth,
              children: [
                for (final event in sections.popular) _popular(event, now),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// A section of a wide page: its [header], 8, and its [content].
  Widget _section(Widget header, Widget content) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [header, const SizedBox(height: 8), content],
    );
  }

  /// The headers of the three sections, and the cards (the same on a phone and on a
  /// wide page).
  static const _liveHeader = EventsSectionHeader(
    title: 'Live Near You',
    leadingIconAsset: 'assets/icons/navigation_13.svg',
    label: 'Radar active',
    labelColor: AppColors.actionPrimary,
  );

  static const _popularHeader = EventsSectionHeader(title: 'Popular Tonight');

  Widget _invitationsHeader(int count) {
    return EventsSectionHeader(
      title: 'Your Invitations',
      label: '$count pending',
    );
  }

  Widget _liveCard(EventRoom live, double distance) {
    return LiveNearYouCard(
      distance: distanceText(distance),
      title: live.title,
      hostName: live.creatorName,
      hostId: live.creatorId,
      hostAvatar: avatarImage(live.creatorAvatarUrl),
      hostPremium: live.creatorPremium,
      onJoin: () => _openRoom(live),
    );
  }

  Widget _invitation(EventRoom event, DateTime now) {
    return InvitationCard(
      inviterName: event.creatorName,
      inviterId: event.creatorId,
      inviterAvatar: avatarImage(event.creatorAvatarUrl),
      inviterPremium: event.creatorPremium,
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
