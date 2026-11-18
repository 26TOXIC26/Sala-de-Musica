import 'package:flutter/foundation.dart' show kIsWeb, listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../core/photos/photo_picker.dart';
import '../../core/validation/field_rules.dart';
import '../../data/my_profile.dart';
import '../../data/plan.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_tappable.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/premium_ring.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/responsive_layout.dart';
import '../../shared/widgets/status_pill.dart';
import '../auth/form_input.dart';
import 'add_genre_sheet.dart';
import 'edit_layer_card.dart';
import 'genre_editor.dart';
import 'photo_field.dart';
import 'photo_sheet.dart';
import 'profile_frame.dart';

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
/// - **The photo** (mini phase 8.3): a tap on the photo (it has a small camera) or on
///   the field *Profile photo* opens the sheet *Profile photo* ([showPhotoSheet]): *Choose
///   from gallery*, *Take a photo* and *Remove photo*. A photo that is chosen shows in the
///   ring at once, but nothing is sent until *Save*, like for the other fields. The field
///   says what will happen (*New photo selected*, *Photo will be removed*).
/// - Both *Save* buttons do the same thing. They first check the name (the only field
///   that has a rule); a field that is wrong shows its message and gets the cursor. Then
///   they send **what changed**: the photo first (a new one is sent, or the old one is
///   removed), then the texts (only the ones that changed); a user who changed nothing
///   just goes back to the Profile tab. While the backend works the buttons and the
///   fields are pale and the big button shows a spinner. A field that the backend refuses
///   shows the message of the backend; any other problem (no network, a crash, a file that
///   is not a picture) shows an error banner above the big button, and a photo that was not
///   sent stays chosen. A good answer shows *Profile saved.* and opens the Profile tab.
class EditProfileForm extends StatefulWidget {
  const EditProfileForm({
    super.key,
    required this.profile,
    required this.onSave,
    this.pickPhoto,
    this.onUploadPhoto,
    this.onRemovePhoto,
  });

  /// What the user has now.
  final MyProfile profile;

  /// Sends the changes to the backend. The keys are the names of the API:
  /// `display_name`, `public_bio`, `friends_only_bio`, `private_notes` and
  /// `music_preferences`. It finishes when the backend has answered, and throws an
  /// [ApiException] when the backend refuses.
  final Future<void> Function(Map<String, Object?> changes) onSave;

  /// Opens the gallery or the camera and gives the photo, or `null` when the user closed
  /// it. Throws a [PhotoPickerException] when it cannot open. `null` (the default) means
  /// that the page cannot change the photo: the photo and the field *Profile photo* do
  /// nothing.
  final Future<PickedPhoto?> Function(PhotoSource source)? pickPhoto;

  /// Sends the chosen photo, and throws an [ApiException] when the backend refuses it.
  final Future<void> Function(PickedPhoto photo)? onUploadPhoto;

  /// Removes the photo of the user, and throws an [ApiException] when it fails.
  final Future<void> Function()? onRemovePhoto;

  @override
  State<EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<EditProfileForm> {
  // The name is the only field that has a rule (the rules are in `field_rules.dart`).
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

  /// The photo that the user chose and that is not sent yet, or `null`.
  PickedPhoto? _newPhoto;

  /// `true`: the user asked to remove the photo that they have (sent with *Save*).
  bool _removePhoto = false;

  /// `true` while the gallery or the camera is open: a second tap does nothing.
  bool _isPicking = false;

  /// `true` while we wait for the answer of the backend.
  bool _isSaving = false;

  /// The sentence of a problem that is not about a field (no network...). It
  /// shows in an error banner above the big button.
  String? _problem;

  /// The bar of *Save changes* when it is the end of the list (a short window), so
  /// the list can scroll to its banner.
  final _barKey = GlobalKey();

  List<FormInput> get _inputs => [_name];

  @override
  void initState() {
    super.initState();
    for (final input in _inputs) {
      input.focusNode.addListener(() => _onFocusChanged(input));
    }
  }

  @override
  void dispose() {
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

  /// A problem is shown. On a short window the banner is at the end of the list,
  /// maybe out of sight (the user pressed the *Save* of the top bar): the list
  /// scrolls down to it. The bar stuck at the bottom is always in sight.
  void _revealProblem() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final bar = _barKey.currentContext;
      if (!mounted || bar == null || _problem == null) return;
      Scrollable.ensureVisible(
        bar,
        alignment: 1,
        duration: const Duration(milliseconds: 250),
      );
    });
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

  /// What the user changed in the texts, under the names of the API. A field that has the
  /// same text as before is not in the list: the backend does not need it, and a
  /// change made on another phone is not undone by mistake. The texts are sent
  /// without the spaces around them. (The photo is sent apart, see [_save].)
  Map<String, Object?> _changes() {
    final profile = widget.profile;
    return {
      if (_name.controller.text != profile.displayName)
        'display_name': _name.controller.text.trim(),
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
    final photo = _newPhoto;
    final removePhoto = _removePhoto;
    if (changes.isEmpty && photo == null && !removePhoto) {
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
      // The photo first: a photo that the backend refuses must not leave the texts
      // half saved. Once it is sent it is not "to send" any more (a second try after
      // a problem with the texts must not send it again).
      if (photo != null) {
        await widget.onUploadPhoto!(photo);
        _newPhoto = null;
      } else if (removePhoto) {
        await widget.onRemovePhoto!();
        _removePhoto = false;
      }
      if (changes.isNotEmpty) await widget.onSave(changes);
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
      _revealProblem();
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
    _name.serverError = name;
    return name != null;
  }

  /// The photo that the ring shows: the one that was chosen, else the one the user has
  /// (none after *Remove photo*).
  ImageProvider? get _shownPhoto {
    if (_removePhoto) return null;
    final chosen = _newPhoto;
    if (chosen != null) return MemoryImage(chosen.bytes);
    final url = widget.profile.avatarUrl;
    return url == null ? null : NetworkImage(url);
  }

  /// Is there a photo to remove?
  bool get _hasPhoto =>
      !_removePhoto && (_newPhoto != null || widget.profile.avatarUrl != null);

  /// What the field *Profile photo* says.
  String get _photoStatus {
    if (_removePhoto) return 'Photo will be removed';
    if (_newPhoto != null) return 'New photo selected';
    return widget.profile.avatarUrl == null ? 'Add a photo' : 'Change photo';
  }

  /// A tap on the photo or on the field *Profile photo*: asks what to do, and does it.
  Future<void> _changePhoto() async {
    // (The ring and the field are off while the page saves: no check of that here.)
    if (_isPicking || widget.pickPhoto == null) return;
    final choice = await showPhotoSheet(
      context,
      hasPhoto: _hasPhoto,
      canTakePhoto: !kIsWeb,
    );
    if (choice == null || !mounted) return;
    if (choice == PhotoChoice.remove) {
      setState(() {
        // A photo that was only chosen is simply dropped; the one that the backend has
        // is removed with *Save*.
        _newPhoto = null;
        _removePhoto = widget.profile.avatarUrl != null;
        _problem = null;
      });
      return;
    }
    setState(() => _isPicking = true);
    try {
      final photo = await widget.pickPhoto!(
        choice == PhotoChoice.camera ? PhotoSource.camera : PhotoSource.gallery,
      );
      if (!mounted) return;
      setState(() {
        _isPicking = false;
        if (photo != null) {
          _newPhoto = photo;
          _removePhoto = false;
        }
        _problem = null;
      });
    } on PhotoPickerException catch (error) {
      if (!mounted) return;
      setState(() {
        _isPicking = false;
        _problem = error.message;
      });
      _revealProblem();
    }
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final size = WindowSize.forWidth(width);
        if (!size.isCompact) return _wide(context, width, size);
        return Column(
          children: [
            _topBar(),
            Expanded(
              child: SingleChildScrollView(
                // Figma: 24 above, 20 at the sides, 32 under.
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _photoRing(),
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
      },
    );
  }

  /// The form on a wide window (bonus VI.1), [width] wide.
  ///
  /// A tablet keeps the one column of the phone, a form column in the middle
  /// ([AppLayout.formMaxWidth]). From [WindowSize.expanded] the photo and the fields
  /// about the person are a column on the left ([ProfileFrame.personaWidth]) and the
  /// 3 layers are a column of form on the right, like the Profile tab. The bar of
  /// *Save changes* keeps the whole width of the window, its button stands under the
  /// content on the right, as wide as on a phone ([ProfileFrame.buttonMaxWidth]) in
  /// every layout, so it is never a long bar.
  ///
  /// A phone held sideways has little height: it keeps the one column, and the bar
  /// is not stuck at the bottom there, it is the end of the list (the *Save* of the
  /// top bar stays in sight).
  Widget _wide(BuildContext context, double width, WindowSize size) {
    final short = AppLayout.isShort(MediaQuery.sizeOf(context).height);
    final twoColumns = size.atLeast(WindowSize.expanded) && !short;
    final maxWidth = twoColumns
        ? ProfileFrame.editMaxWidth
        : AppLayout.formMaxWidth;
    final side = AppLayout.sideInset(width, maxWidth: maxWidth);
    final bar = _SaveBar(
      key: short ? _barKey : null,
      isSaving: _isSaving,
      problem: _problem,
      onPressed: _save,
      sticky: !short,
      side: side,
      buttonMaxWidth: ProfileFrame.buttonMaxWidth,
    );
    return Column(
      children: [
        _topBar(contentMaxWidth: maxWidth),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(side, 24, side, short ? 24 : 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // One under the other (the order of the phone) or side by side. Each
                // column is a group for the Tab key: it goes down the photo and the
                // fields first, then down the layers.
                TwoPane(
                  startWidth: ProfileFrame.personaWidth,
                  breakpoint: ProfileFrame.twoColumnsFrom,
                  stackedGap: 24,
                  start: FocusTraversalGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _photoRing(),
                        const SizedBox(height: 24),
                        _identity(),
                      ],
                    ),
                  ),
                  end: FocusTraversalGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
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
                if (short) bar,
              ],
            ),
          ),
        ),
        if (!short) bar,
      ],
    );
  }

  /// The top bar with *Save*. On a wide window [contentMaxWidth] puts its buttons at
  /// the edges of the content.
  Widget _topBar({double? contentMaxWidth}) {
    return AppTopBar(
      title: 'Edit profile',
      // The arrow waits while we send the changes (an answer that comes after
      // the user has left would be lost).
      onBack: _isSaving ? () {} : () => context.go(AppRoutes.profile),
      // Pale while we wait.
      trailing: TopBarTextAction(
        label: 'Save',
        onPressed: _isSaving ? null : _save,
      ),
      contentMaxWidth: contentMaxWidth,
    );
  }

  Widget _photoRing() {
    return _PhotoRing(
      image: _shownPhoto,
      // A Premium account has the ring of the primary color here too (bonus VI.3).
      premium: widget.profile.plan == Plan.premium,
      canChange: widget.pickPhoto != null,
      // Pale while we wait for the backend, like the fields.
      onTap: _isSaving ? null : _changePhoto,
    );
  }

  /// The 3 fields about the person: the photo, the name and the email (that cannot be
  /// changed). Figma: 18 pixels apart.
  Widget _identity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // While we wait for the backend the fields are pale.
        PhotoField(
          status: _photoStatus,
          onPressed: widget.pickPhoto == null || _isSaving
              ? null
              : _changePhoto,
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
/// of 96 inside. Figma: "Profile photo". When the photo [canChange], a small camera
/// (a cyan round of 36, with a line of the page color around it) sits on the lower
/// right of the ring, and a tap on the ring ([onTap]) opens the sheet *Profile photo*.
/// While [onTap] is `null` (the page saves) the ring is pale (40%) and does nothing.
class _PhotoRing extends StatelessWidget {
  const _PhotoRing({
    required this.image,
    this.premium = false,
    required this.canChange,
    required this.onTap,
  });

  /// The picture, or `null` for none.
  final ImageProvider? image;

  /// `true` for a Premium account: the ring is the primary color, with its halo (the same 104).
  final bool premium;

  /// `false`: the ring is only a picture (no camera).
  final bool canChange;

  /// What a tap does. `null`: nothing for now.
  final VoidCallback? onTap;

  /// The ring: the picture of 96 and 4 around it.
  static const double _ringSize = 104;

  @override
  Widget build(BuildContext context) {
    final ring = premium
        ? PremiumRing(width: 4, child: AppAvatar(size: 96, image: image))
        : DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfaceTealTint,
              shape: BoxShape.circle,
            ),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: AppAvatar(size: 96, image: image),
            ),
          );
    if (!canChange) return Center(child: ring);
    return Center(
      child: Opacity(
        opacity: onTap == null ? 0.4 : 1,
        child: Semantics(
          button: true,
          enabled: onTap != null,
          label: 'Change profile photo',
          onTap: onTap,
          child: ExcludeSemantics(
            // A button for the mouse and the keyboard of a computer too.
            child: AppTappable(
              onTap: onTap,
              borderRadius: BorderRadius.circular(_ringSize / 2),
              // The camera is drawn outside of the ring (it does not change the size of
              // the ring, so the page below does not move).
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  ring,
                  Positioned(right: -4, bottom: -4, child: _Camera()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The small camera on the lower right of the photo: a cyan round of 36 with a line of the
/// page color around it, so it stands out from the ring.
class _Camera extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.actionPrimary,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.backgroundPage, width: 3),
      ),
      child: SizedBox(
        width: 36,
        height: 36,
        child: Center(
          child: SvgPicture.asset(
            'assets/icons/camera_20.svg',
            width: 16,
            height: 16,
            colorFilter: const ColorFilter.mode(
              AppColors.backgroundPage,
              BlendMode.srcIn,
            ),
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
///
/// On a wide window the bar keeps the whole width (its color hides the list that
/// scrolls under it) and its content stands [side] from the edges, under the
/// content of the page; the button is at most [buttonMaxWidth] wide, on the right.
/// On a short window the bar is not [sticky]: it is the end of
/// the list, 32 under the last card.
class _SaveBar extends StatelessWidget {
  const _SaveBar({
    super.key,
    required this.isSaving,
    required this.problem,
    required this.onPressed,
    this.sticky = true,
    this.side = 20,
    this.buttonMaxWidth,
  });

  /// `true` while we wait for the backend: the button shows a spinner.
  final bool isSaving;

  /// The sentence of a problem that is not about a field, or `null`.
  final String? problem;

  final VoidCallback onPressed;

  /// `true`: the bar at the bottom of the page. `false`: the end of the list.
  final bool sticky;

  /// The space at the left and at the right of a [sticky] bar.
  final double side;

  /// The widest that the button gets, or `null`: the whole width.
  final double? buttonMaxWidth;

  @override
  Widget build(BuildContext context) {
    // `isLoading` shows a spinner and ignores taps while we wait.
    final button = PrimaryButton(
      label: 'Save changes',
      isLoading: isSaving,
      onPressed: onPressed,
    );
    final maxWidth = buttonMaxWidth;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (problem != null) ...[
          AppBanner(kind: AppBannerKind.error, message: problem!),
          const SizedBox(height: 12),
        ],
        if (maxWidth == null)
          button
        else
          Align(
            alignment: Alignment.centerRight,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: button,
            ),
          ),
      ],
    );
    if (!sticky) {
      return Padding(padding: const EdgeInsets.only(top: 32), child: content);
    }
    return ColoredBox(
      color: AppColors.backgroundPage,
      child: Padding(
        padding: EdgeInsets.fromLTRB(side, 16, side, 24),
        child: content,
      ),
    );
  }
}
