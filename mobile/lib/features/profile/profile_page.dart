import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../core/format/mask_email.dart';
import '../../data/my_profile.dart';
import '../../data/my_profile_controller.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_header.dart';
import 'friends_only_card.dart';
import 'private_vault_card.dart';
import 'profile_persona_card.dart';
import 'public_information_card.dart';

/// The Profile tab.
///
/// Figma: "Music Room — Listener Profile" (`1:1569`). It shows the profile of the
/// user who is logged in, loaded with `GET users/me/` ([myProfileProvider]):
///
/// - while the call runs: a spinner;
/// - when it fails: an error banner with *Try again*;
/// - when it works: the header, the card with the picture and the name, the title
///   *Information Access Layers*, and the 3 layers of information (*Public
///   Information*, *Friends-Only Circle* and *Private Vault*).
///
/// The round button with the gear (it opens Settings) is there in the 3 cases: a
/// user whose server address is wrong needs it to fix the address.
///
/// What the Figma page has and the app does not draw (the backend has nothing
/// for it): the button *Share*, the pill *Brooklyn Node Active*, the cast icon,
/// the handle and the date of joining, *Premium Member*, the 3 numbers (rooms,
/// crates, followers), the recent rooms, the radar and the devices.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myProfileProvider);

    return SafeArea(
      // The bottom bar (see `MainShell`) is under the page: the page scrolls
      // behind it, and keeps its own space at the end of the list.
      bottom: false,
      child: Column(
        children: [
          AppHeader(
            title: 'Profile',
            trailing: AppAvatar(size: 32, image: _pictureOf(profile.value)),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                20,
                32 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Figma: a row of 44 pixels, the buttons are 4 pixels down.
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: _SettingsButton(
                        onPressed: () => context.go(AppRoutes.settings),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...profile.when(
                    loading: () => [const _Loading()],
                    error: (error, stackTrace) => [
                      AppBanner(
                        kind: AppBannerKind.error,
                        message: ApiException.from(error).message,
                        linkLabel: 'Try again',
                        onLinkPressed: () =>
                            ref.read(myProfileProvider.notifier).reload(),
                      ),
                    ],
                    data: (profile) => _layers(context, profile),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The picture of the user: the address that the backend has, or `null`.
  static ImageProvider? _pictureOf(MyProfile? profile) {
    final url = profile?.avatarUrl;
    return url == null ? null : NetworkImage(url);
  }

  /// The card of the person and the 3 layers, for a profile that is loaded.
  List<Widget> _layers(BuildContext context, MyProfile profile) {
    return [
      ProfilePersonaCard(
        name: profile.displayName,
        image: _pictureOf(profile),
        // Both buttons open the Edit page: the 3 privacy layers are on it.
        onEdit: () => context.go(AppRoutes.editProfile),
        onPrivacy: () => context.go(AppRoutes.editProfile),
      ),
      const SizedBox(height: 16),
      const _SectionTitle(),
      const SizedBox(height: 16),
      PublicInformationCard(
        bio: profile.publicBio,
        genres: profile.musicPreferences,
      ),
      const SizedBox(height: 16),
      FriendsOnlyCard(
        bio: profile.friendsOnlyBio,
        onOpenFriends: () => context.go(AppRoutes.friends),
      ),
      const SizedBox(height: 16),
      PrivateVaultCard(
        notes: profile.privateNotes,
        maskedEmail: maskEmail(profile.email),
      ),
    ];
  }
}

/// The spinner of a page that waits for its data. A screen reader says what
/// is loading.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 80),
      child: Center(
        child: CircularProgressIndicator(
          color: AppColors.accentCyan,
          semanticsLabel: 'Loading your profile',
        ),
      ),
    );
  }
}

/// The round button with the gear that opens Settings (40 pixels).
///
/// Figma: "Button - Settings". The Settings page has no other way in: it is
/// outside the tabs.
class _SettingsButton extends StatelessWidget {
  const _SettingsButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        shape: BoxShape.circle,
        boxShadow: AppShadows.subtle,
      ),
      child: IconButton(
        tooltip: 'Settings',
        onPressed: onPressed,
        style: IconButton.styleFrom(
          fixedSize: const Size(40, 40),
          padding: EdgeInsets.zero,
          // On a phone Material makes a button at least 48 pixels wide, which
          // would make the circle bigger than Figma's 40 and push the page down.
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: SvgPicture.asset(
          'assets/icons/settings.svg',
          colorFilter: const ColorFilter.mode(
            AppColors.textPrimary,
            BlendMode.srcIn,
          ),
        ),
      ),
    );
  }
}

/// The small cyan label and the title above the 3 layers of information.
///
/// Figma: "Privacy Tier Architecture Overview Header". (The small sliders icon
/// on its right has no job in the plan, so it is not drawn.)
class _SectionTitle extends StatelessWidget {
  const _SectionTitle();

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Figma: 4 pixels above the label.
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Figma: Label/12/Medium — 16 tracking 0.6, in cyan.
          Text(
            'PRIVACY ARCHITECTURE',
            style: AppText.label.copyWith(color: AppColors.accentCyan),
          ),
          // Figma: Plus Jakarta Sans SemiBold 18 — 24, tracking -0.09.
          Text(
            'Information Access Layers',
            style: AppText.title18.copyWith(
              height: 24 / 18,
              letterSpacing: -0.09,
            ),
          ),
        ],
      ),
    );
  }
}
