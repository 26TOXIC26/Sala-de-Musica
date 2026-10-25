import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/format/distance_text.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/app_text_field.dart';
import '../profile/my_avatar.dart';
import 'event_filter_bar.dart';
import 'events_intro.dart';
import 'events_section_header.dart';
import 'invitation_card.dart';
import 'live_near_you_card.dart';
import 'popular_event_card.dart';

/// The Events tab: the header, the title with the radar button, the search box, the
/// filter chips, and under them the three sections *Live Near You*, *Your Invitations*
/// and *Popular Tonight*, 24 apart.
///
/// Figma: the frame "Music Room — Events Discovery" (`1:502`). The cast icon of the
/// header and the green dot on the picture are not drawn (the app has nothing behind
/// them yet). **The cards show fake data** for now (mini phase 4.5): mini phase 4.6
/// gives them the events of the backend, and makes the chips and the search filter
/// them. Each card leaves out what the API has no data for (see its own comment).
class EventsPage extends StatefulWidget {
  const EventsPage({super.key});

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  final _search = TextEditingController();

  /// The filters that are on. Figma has *Live now* on.
  final Set<EventFilter> _filters = {EventFilter.liveNow};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggle(EventFilter filter) {
    setState(() {
      if (!_filters.remove(filter)) _filters.add(filter);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      // The bottom bar (see `MainShell`) is under the page: the page scrolls behind
      // it, and keeps its own space at the end of the list.
      bottom: false,
      child: Column(
        children: [
          const AppHeader(title: 'Events', trailing: MyAvatar()),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: 24 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: EventsIntro(),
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
                    ),
                  ),
                  const SizedBox(height: 16),
                  EventFilterBar(selected: _filters, onToggle: _toggle),
                  const SizedBox(height: 24),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: _FakeSections(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The three sections of the Events tab, with fake data (the pictures are samples
/// of the Figma file). Mini phase 4.6 replaces this with the events of the backend.
class _FakeSections extends StatelessWidget {
  const _FakeSections();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const EventsSectionHeader(
          title: 'Live Near You',
          leadingIconAsset: 'assets/icons/navigation_13.svg',
          label: 'Radar active',
          labelColor: AppColors.actionPrimary,
        ),
        const SizedBox(height: 8),
        LiveNearYouCard(
          cover: const AssetImage('assets/images/event_cover_live.jpg'),
          distance: distanceText(120),
          title: 'Sunday Rooftop Session',
          hostName: 'Maya Lin',
          hostAvatar: const AssetImage('assets/images/event_host_1.jpg'),
          nowPlaying: 'Daylight — Harry Styles',
        ),
        const SizedBox(height: 24),
        const EventsSectionHeader(
          title: 'Your Invitations',
          label: '1 pending',
        ),
        const SizedBox(height: 8),
        const InvitationCard(
          inviterName: 'Julian',
          inviterAvatar: AssetImage('assets/images/event_invite_avatar.jpg'),
          eventTitle: 'Midnight Grooves',
          when: 'Tonight at 10:00 PM',
        ),
        const SizedBox(height: 24),
        const EventsSectionHeader(
          title: 'Popular Tonight',
          label: 'See all',
          labelColor: AppColors.actionPrimary,
          showChevron: true,
        ),
        const SizedBox(height: 8),
        const PopularEventCard(
          image: AssetImage('assets/images/event_popular_1.jpg'),
          isPublic: true,
          startsIn: 'Starts in 40m',
          title: 'Warehouse Dub & Deep House',
          hostName: 'Devon Vance',
          info: PopularEventInfo.upNext('Bicep — Glue'),
        ),
        const SizedBox(height: 8),
        const PopularEventCard(
          image: AssetImage('assets/images/event_popular_2.jpg'),
          isPublic: false,
          title: 'Golden Hour Vinyl Club',
          hostName: 'Elena Rostova',
          info: PopularEventInfo.theme("'70s Japanese City Pop"),
        ),
      ],
    );
  }
}
