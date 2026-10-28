import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../shared/widgets/back_top_bar.dart';
import '../profile/my_avatar.dart';
import 'devices_intro.dart';
import 'devices_sample.dart';

/// The devices page (`/profile/devices`): the copies of the app where the user is
/// logged in, and the friends who control their music (the third service of the
/// subject, *Music Control Delegation*; plan.md 5.11).
///
/// Figma: *Delegated Music Control & Devices* (`1:2360`), 390 wide. The page scrolls
/// under the frosted [BackTopBar] (*Delegated Audio Devices*): the introduction, then 8
/// and the devices (20 at the sides, 16 between the heading and each card), the note
/// about safety, and 40 under it. Mini phase 7.3 draws the devices of Figma
/// ([sampleDeviceCards]); 7.4 reads the real ones.
class DevicesPage extends StatelessWidget {
  const DevicesPage({super.key});

  /// The arrow goes to the Profile tab: the page is opened with `go` (from the link of
  /// the Private Vault card, or at its address).
  void _back(BuildContext context) => context.go(AppRoutes.profile);

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    final cards = sampleDeviceCards();
    return Scaffold(
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
              top: insets.top + 64,
              bottom: insets.bottom + 40,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const DevicesIntro(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Column(
                    children: [
                      DevicesHeading(count: cards.length, onRescan: () {}),
                      for (final card in cards) ...[
                        const SizedBox(height: 16),
                        card,
                      ],
                    ],
                  ),
                ),
                const DevicesSafetyNote(),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: BackTopBar(
              title: 'Delegated Audio Devices',
              onBack: () => _back(context),
              trailing: const MyAvatar(),
            ),
          ),
        ],
      ),
    );
  }
}
