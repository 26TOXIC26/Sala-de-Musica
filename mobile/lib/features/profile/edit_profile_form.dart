import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../core/validation/field_rules.dart';
import '../../data/my_profile.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/status_pill.dart';
import '../auth/form_input.dart';
import 'add_genre_sheet.dart';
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
/// user has now.
///
/// - The genres are live: a tap on a chip removes it, a tap on a suggestion adds
///   it, and *+ Add genre* opens the sheet for a name of the user.
/// - Both *Save* buttons do the same thing. They first check the two fields that
///   have a rule (the name and the picture address); a field that is wrong shows
///   its message and gets the cursor. Then they send **only what changed** (a
///   user who changed nothing just goes back to the Profile tab). While the
///   backend works the buttons and the fields are pale and the big button shows a
///   spinner. A field that the backend refuses shows the message of the backend;
///   any other problem (no network, a crash) shows an error banner above the big
///   button. A good answer shows *Profile saved.* and opens the Profile tab.
class EditProfileForm extends StatefulWidget {
  const EditProfileForm({
    super.key,
    required this.profile,
    required this.onSave,
  });

  /// What the user has now.
  final MyProfile profile;

  /// Sends the changes to the backend. The keys are the names of the API:
  /// `display_name`, `avatar_url`, `public_bio`, `friends_only_bio`,
  /// `private_notes` and `music_preferences`. It finishes when the backend has
  /// answered, and throws an [ApiException] when the backend refuses.
  final Future<void> Function(Map<String, Object?> changes) onSave;

  @override
  State<EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<EditProfileForm> {
  // The two fields that have a rule (the rules are in `field_rules.dart`).
  late final FormInput _avatarLink = FormInput(avatarLinkError)
    ..controller.text = widget.profile.avatarUrl ?? '';
  late final FormInput _name = FormInput(displayNameError)
    ..controller.text = widget.profile.displayName;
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

  /// `true` while we wait for the answer of the backend.
  bool _isSaving = false;

  /// The sentence of a problem that is not about a field (no network...). It
  /// shows in an error banner above the big button.
  String? _problem;

  List<FormInput> get _inputs => [_avatarLink, _name];

  @override
  void initState() {
    super.initState();
    for (final input in _inputs) {
      input.focusNode.addListener(() => _onFocusChanged(input));
    }
  }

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

  void _onFocusChanged(FormInput input) {
    // The user left the field: from now on it shows its message (if it has one).
    if (mounted && !input.focusNode.hasFocus && !input.left) {
      setState(() => input.left = true);
    }
  }

  /// The user wrote in a field with a rule: its message from the backend is not
  /// true any more, and neither is the banner.
  void _onInputChanged(FormInput input) {
    setState(() {
      input.serverError = null;
      _problem = null;
    });
  }

  /// The user wrote in a text area, or changed the genres.
  void _clearProblem() {
    if (_problem != null) setState(() => _problem = null);
  }

  void _removeGenre(String genre) {
    setState(() {
      _genres.remove(genre);
      _problem = null;
    });
  }

  void _addGenre(String genre) {
    setState(() {
      _genres.add(genre);
      _problem = null;
    });
  }

  /// *+ Add genre*: asks for the name in a sheet.
  Future<void> _askForGenre() async {
    final name = await showAddGenreSheet(context, existing: _genres);
    if (name == null || !mounted) return;
    _addGenre(name);
  }

  /// What the user changed, under the names of the API. A field that has the same
  /// text as before is not in the list: the backend does not need it, and a
  /// change made on another phone is not undone by mistake. The texts are sent
  /// without the spaces around them, and an empty picture address is `null`.
  Map<String, Object?> _changes() {
    final profile = widget.profile;
    final link = _avatarLink.controller.text.trim();
    return {
      if (_name.controller.text != profile.displayName)
        'display_name': _name.controller.text.trim(),
      if (_avatarLink.controller.text != (profile.avatarUrl ?? ''))
        'avatar_url': link.isEmpty ? null : link,
      if (_publicBio.text != profile.publicBio)
        'public_bio': _publicBio.text.trim(),
      if (_friendsBio.text != profile.friendsOnlyBio)
        'friends_only_bio': _friendsBio.text.trim(),
      if (_privateNotes.text != profile.privateNotes)
        'private_notes': _privateNotes.text.trim(),
      if (!listEquals(_genres, profile.musicPreferences))
        'music_preferences': [..._genres],
    };
  }

  /// Both *Save* buttons.
  Future<void> _save() async {
    // A second tap while we wait must not send it twice.
    if (_isSaving) return;

    // The user has seen every field now: a field that is wrong shows its message
    // and gets the cursor (the page scrolls to it).
    final wrong = _inputs.where((input) => !input.isValid).firstOrNull;
    if (wrong != null) {
      setState(() {
        for (final input in _inputs) {
          input.left = true;
        }
      });
      wrong.focusNode.requestFocus();
      return;
    }

    final changes = _changes();
    if (changes.isEmpty) {
      // Nothing to send: the Profile tab is what the user wants to see.
      context.go(AppRoutes.profile);
      return;
    }

    setState(() {
      _isSaving = true;
      _problem = null;
      for (final input in _inputs) {
        input.serverError = null;
      }
    });

    try {
      await widget.onSave(changes);
    } catch (error) {
      // The user may have left the page while we waited (a dead login sends the
      // user to Welcome). Then the answer is not for anybody.
      if (!mounted) return;
      final problem = ApiException.from(error);
      setState(() {
        _isSaving = false;
        if (!(problem.kind == ApiErrorKind.invalid &&
            _showFieldProblems(problem))) {
          _problem = problem.message;
        }
      });
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Profile saved.')));
    context.go(AppRoutes.profile);
  }

  /// Puts what the backend refused under the right field. Gives `false` when the
  /// problem is about no field that we have (then the banner says it).
  bool _showFieldProblems(ApiException problem) {
    final name = problem.fieldErrors['display_name'];
    final link = problem.fieldErrors['avatar_url'];
    _name.serverError = name;
    _avatarLink.serverError = link;
    return name != null || link != null;
  }

  /// The suggestions that the user does not have yet (none when the user has
  /// the most genres: the backend refuses more).
  List<String> get _suggestions {
    if (_genres.length >= maxGenres) return const [];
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
          // The arrow waits while we send the changes (an answer that comes after
          // the user has left would be lost).
          onBack: _isSaving ? () {} : () => context.go(AppRoutes.profile),
          // Pale while we wait.
          trailing: TopBarTextAction(
            label: 'Save',
            onPressed: _isSaving ? null : _save,
          ),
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
        _SaveBar(isSaving: _isSaving, problem: _problem, onPressed: _save),
      ],
    );
  }

  /// The 3 fields about the person: the picture address, the name and the email
  /// (that cannot be changed). Figma: 18 pixels apart.
  Widget _identity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // While we wait for the backend the fields are pale.
        AppTextField(
          controller: _avatarLink.controller,
          focusNode: _avatarLink.focusNode,
          enabled: !_isSaving,
          label: 'Avatar link',
          hintText: 'https://…',
          errorText: _avatarLink.message,
          keyboardType: TextInputType.url,
          autocorrect: false,
          textInputAction: TextInputAction.next,
          onChanged: (_) => _onInputChanged(_avatarLink),
        ),
        const SizedBox(height: 18),
        AppTextField(
          controller: _name.controller,
          focusNode: _name.focusNode,
          enabled: !_isSaving,
          label: 'Display name',
          errorText: _name.message,
          textInputAction: TextInputAction.next,
          onChanged: (_) => _onInputChanged(_name),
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
          enabled: !_isSaving,
          label: 'Public bio',
          minLines: 3,
          maxLines: 6,
          maxLength: publicBioMaxLength,
          onChanged: (_) => _clearProblem(),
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
        // While we wait for the backend the chips and the button do nothing.
        GenreEditor(
          genres: _genres,
          suggestions: _suggestions,
          onRemove: _isSaving ? null : _removeGenre,
          onAdd: _isSaving ? null : _addGenre,
          onAddNew: _isSaving ? null : _askForGenre,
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
          enabled: !_isSaving,
          label: 'Friends-only bio',
          minLines: 3,
          maxLines: 6,
          onChanged: (_) => _clearProblem(),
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
          enabled: !_isSaving,
          label: 'Private notes',
          minLines: 3,
          maxLines: 6,
          onChanged: (_) => _clearProblem(),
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
/// save action", 92 high: 16 above the button, 24 under it. (The page wraps the
/// form in a `SafeArea`, so the line of the home button of the phone is not
/// counted here.)
///
/// Figma has no banner here. Ours sits right above the button, so it is in sight
/// when the user has just pressed it, wherever the page was scrolled to.
class _SaveBar extends StatelessWidget {
  const _SaveBar({
    required this.isSaving,
    required this.problem,
    required this.onPressed,
  });

  /// `true` while we wait for the backend: the button shows a spinner.
  final bool isSaving;

  /// The sentence of a problem that is not about a field, or `null`.
  final String? problem;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.backgroundPage,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (problem != null) ...[
              AppBanner(kind: AppBannerKind.error, message: problem!),
              const SizedBox(height: 12),
            ],
            // `isLoading` shows a spinner and ignores taps while we wait.
            PrimaryButton(
              label: 'Save changes',
              isLoading: isSaving,
              onPressed: onPressed,
            ),
          ],
        ),
      ),
    );
  }
}
