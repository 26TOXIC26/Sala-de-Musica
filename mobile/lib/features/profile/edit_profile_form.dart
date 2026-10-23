import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../data/my_profile.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/status_pill.dart';
import 'edit_layer_card.dart';
import 'genre_editor.dart';

/// The most characters of the public bio. The design shows a counter (`103 /
/// 300`). The backend has no limit: this one is only the phone's.
const int publicBioMaxLength = 300;

/// The form of the Edit profile page, for a profile that is loaded: the top bar
/// with *Save*, the photo, the fields, the 3 cards of the layers, and the bar
/// *Save changes* at the bottom.
///
/// Figma: "Music Room — Edit profile" (`17:48887`). The fields start with what the
/// user has now. Mini phase 2.9 is the look: both *Save* buttons look active and
/// do nothing, and the genre chips do not react yet (2.10 makes them work and
/// sends the changes).
class EditProfileForm extends StatefulWidget {
  const EditProfileForm({super.key, required this.profile});

  /// What the user has now.
  final MyProfile profile;

  @override
  State<EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<EditProfileForm> {
  late final TextEditingController _avatarLink = TextEditingController(
    text: widget.profile.avatarUrl ?? '',
  );
  late final TextEditingController _name = TextEditingController(
    text: widget.profile.displayName,
  );
  late final TextEditingController _email = TextEditingController(
    text: widget.profile.email,
  );
  late final TextEditingController _publicBio = TextEditingController(
    text: widget.profile.publicBio,
  );
  late final TextEditingController _friendsBio = TextEditingController(
    text: widget.profile.friendsOnlyBio,
  );
  late final TextEditingController _privateNotes = TextEditingController(
    text: widget.profile.privateNotes,
  );

  /// The genres of the user.
  late final List<String> _genres = [...widget.profile.musicPreferences];

  @override
  void dispose() {
    _avatarLink.dispose();
    _name.dispose();
    _email.dispose();
    _publicBio.dispose();
    _friendsBio.dispose();
    _privateNotes.dispose();
    super.dispose();
  }

  /// The suggestions that the user does not have yet.
  List<String> get _suggestions {
    final have = {for (final genre in _genres) genre.toLowerCase()};
    return [
      for (final genre in defaultGenreSuggestions)
        if (!have.contains(genre.toLowerCase())) genre,
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppTopBar(
          title: 'Edit profile',
          onBack: () => context.go(AppRoutes.profile),
          // The look: it does nothing yet (2.10).
          trailing: TopBarTextAction(label: 'Save', onPressed: () {}),
        ),
        Expanded(
          child: SingleChildScrollView(
            // Figma: 24 above, 20 at the sides, 32 under.
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PhotoRing(url: widget.profile.avatarUrl),
                const SizedBox(height: 24),
                _identity(),
                const SizedBox(height: 24),
                const _PrivacyOverview(),
                const SizedBox(height: 24),
                _publicCard(),
                const SizedBox(height: 24),
                _friendsCard(),
                const SizedBox(height: 24),
                _privateCard(),
              ],
            ),
          ),
        ),
        _SaveBar(onPressed: () {}),
      ],
    );
  }

  /// The 3 fields about the person: the picture address, the name and the email
  /// (that cannot be changed). Figma: 18 pixels apart.
  Widget _identity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          controller: _avatarLink,
          label: 'Avatar link',
          hintText: 'https://…',
          keyboardType: TextInputType.url,
          autocorrect: false,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 18),
        AppTextField(
          controller: _name,
          label: 'Display name',
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 18),
        AppTextField(
          controller: _email,
          label: 'Email',
          isLocked: true,
          helperText: 'You cannot change your email.',
        ),
      ],
    );
  }

  Widget _publicCard() {
    return EditLayerCard(
      iconAsset: 'assets/icons/globe_20.svg',
      iconColor: AppColors.statusSuccess,
      pill: StatusPill(
        text: 'Everyone',
        background: AppColors.surfaceSuccessTint,
        color: AppColors.statusSuccess,
        leading: const StatusPillIcon(
          'assets/icons/globe_12.svg',
          AppColors.statusSuccess,
        ),
      ),
      title: 'Public information',
      children: [
        AppTextField(
          controller: _publicBio,
          label: 'Public bio',
          minLines: 3,
          maxLines: 6,
          maxLength: publicBioMaxLength,
        ),
        // Figma: Body/12/Regular — 18, soft color. It counts as the user types.
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _publicBio,
          builder: (context, value, child) {
            return Text(
              '${value.text.characters.length} / $publicBioMaxLength',
              style: AppText.body12.copyWith(color: AppColors.textSoft),
            );
          },
        ),
        GenreEditor(
          genres: _genres,
          suggestions: _suggestions,
          // The look: the button is not pale, and it does nothing yet (2.10).
          onAddNew: () {},
        ),
      ],
    );
  }

  Widget _friendsCard() {
    return EditLayerCard(
      iconAsset: 'assets/icons/users_20.svg',
      iconColor: AppColors.accentCyan,
      pill: StatusPill(
        text: 'Friends only',
        background: AppColors.surfaceTealTint,
        color: AppColors.accentCyan,
        leading: const StatusPillIcon(
          'assets/icons/users_12.svg',
          AppColors.accentCyan,
        ),
      ),
      title: 'Friends-only circle',
      children: [
        AppTextField(
          controller: _friendsBio,
          label: 'Friends-only bio',
          minLines: 3,
          maxLines: 6,
        ),
        const _Note('Only your accepted friends can read this.'),
      ],
    );
  }

  Widget _privateCard() {
    return EditLayerCard(
      iconAsset: 'assets/icons/shield_check_20.svg',
      iconColor: AppColors.statusWarning,
      pill: StatusPill(
        text: 'Only you',
        background: AppColors.surfaceWarningTint,
        color: AppColors.textWarning,
        leading: const StatusPillIcon(
          'assets/icons/lock_keyhole_12.svg',
          AppColors.textWarning,
        ),
      ),
      title: 'Private vault',
      children: [
        AppTextField(
          controller: _privateNotes,
          label: 'Private notes',
          minLines: 3,
          maxLines: 6,
        ),
        const _Note('Nobody else can ever see this.'),
      ],
    );
  }
}

/// The round photo at the top: a ring of 104 (the cyan at 10%) with the picture
/// of 96 inside. Figma: "Profile photo".
class _PhotoRing extends StatelessWidget {
  const _PhotoRing({required this.url});

  /// The address of the picture, or `null` for none.
  final String? url;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceTealTint,
          shape: BoxShape.circle,
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: AppAvatar(
            size: 96,
            image: url == null ? null : NetworkImage(url!),
          ),
        ),
      ),
    );
  }
}

/// The small cyan label and the title above the 3 cards. Figma: "Privacy
/// overview".
class _PrivacyOverview extends StatelessWidget {
  const _PrivacyOverview();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Figma: Body/12/Medium — 18 tracking 0.8, in cyan.
        Text(
          'PRIVACY ARCHITECTURE',
          style: AppText.body12Medium.copyWith(
            letterSpacing: 0.8,
            color: AppColors.accentCyan,
          ),
        ),
        const SizedBox(height: 4),
        // Figma: Body/14/Medium — 22.
        Text('Information access layers', style: AppText.body14Medium),
      ],
    );
  }
}

/// A small soft line under a text area (*Only your accepted friends can read
/// this.*). Figma: Body/12/Regular — 18.
class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppText.body12.copyWith(color: AppColors.textSoft),
    );
  }
}

/// The bar at the bottom with the big button *Save changes*. Figma: "Sticky
/// save action", 92 high: 16 above the button, 24 under it (and the line of the
/// home button of the phone).
class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.backgroundPage,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: PrimaryButton(label: 'Save changes', onPressed: onPressed),
      ),
    );
  }
}
