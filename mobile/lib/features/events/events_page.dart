import 'package:flutter/material.dart';

import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/app_text_field.dart';
import '../profile/my_avatar.dart';
import 'event_filter_bar.dart';
import 'events_intro.dart';

/// The Events tab: the header, the title with the radar button, the search box and the
/// filter chips. (Under them come the lists of events: mini phases 4.5 and 4.6.)
///
/// Figma: the frame "Music Room — Events Discovery" (`1:502`). The cast icon of the
/// header and the green dot on the picture are not drawn (the app has nothing behind
/// them yet).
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
