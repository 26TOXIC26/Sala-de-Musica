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

class EventsPage extends ConsumerStatefulWidget {
  const EventsPage({super.key});

  static const double cardMinWidth = 296;

  static const double bandMinWidth = 1024;

  static const int liveFlex = 3;
  static const int invitationsFlex = 2;

  static const double searchMaxWidth = 400;
  static const double searchMinWidth = 300;

  static const double wideSectionGap = 32;

  static const double createButtonWidth = 188;
  static const double createButtonGap = 16;
  static const double createButtonRoom = 52 + createButtonGap;

  @override
  ConsumerState<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends ConsumerState<EventsPage> {
  final _search = TextEditingController();

  final _searchKey = GlobalKey();

  final Set<EventFilter> _filters = {EventFilter.liveNow};

  GeoPoint? _position;

  bool _locating = false;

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
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final wide = !WindowSize.forWidth(width).isCompact;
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

  Widget _section(Widget header, Widget content) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [header, const SizedBox(height: 8), content],
    );
  }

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

  void _openRoom(EventRoom event) {
    context.push(AppRoutes.eventRoomFor(event.id));
  }
}
