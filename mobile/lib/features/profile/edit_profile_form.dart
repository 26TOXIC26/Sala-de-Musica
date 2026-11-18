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

const int publicBioMaxLength = 300;

class EditProfileForm extends StatefulWidget {
  const EditProfileForm({
    super.key,
    required this.profile,
    required this.onSave,
    this.pickPhoto,
    this.onUploadPhoto,
    this.onRemovePhoto,
  });

  final MyProfile profile;

  final Future<void> Function(Map<String, Object?> changes) onSave;

  final Future<PickedPhoto?> Function(PhotoSource source)? pickPhoto;

  final Future<void> Function(PickedPhoto photo)? onUploadPhoto;

  final Future<void> Function()? onRemovePhoto;

  @override
  State<EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<EditProfileForm> {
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

  late final List<String> _genres = [...widget.profile.musicPreferences];

  PickedPhoto? _newPhoto;

  bool _removePhoto = false;

  bool _isPicking = false;

  bool _isSaving = false;

  String? _problem;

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
    if (mounted && !input.focusNode.hasFocus && !input.left) {
      setState(() => input.left = true);
    }
  }

  void _onInputChanged(FormInput input) {
    setState(() {
      input.serverError = null;
      _problem = null;
    });
  }

  void _clearProblem() {
    if (_problem != null) setState(() => _problem = null);
  }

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

  Future<void> _askForGenre() async {
    final name = await showAddGenreSheet(context, existing: _genres);
    if (name == null || !mounted) return;
    _addGenre(name);
  }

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

  Future<void> _save() async {
    if (_isSaving) return;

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
      if (photo != null) {
        await widget.onUploadPhoto!(photo);
        _newPhoto = null;
      } else if (removePhoto) {
        await widget.onRemovePhoto!();
        _removePhoto = false;
      }
      if (changes.isNotEmpty) await widget.onSave(changes);
    } catch (error) {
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

  bool _showFieldProblems(ApiException problem) {
    final name = problem.fieldErrors['display_name'];
    _name.serverError = name;
    return name != null;
  }

  ImageProvider? get _shownPhoto {
    if (_removePhoto) return null;
    final chosen = _newPhoto;
    if (chosen != null) return MemoryImage(chosen.bytes);
    final url = widget.profile.avatarUrl;
    return url == null ? null : NetworkImage(url);
  }

  bool get _hasPhoto =>
      !_removePhoto && (_newPhoto != null || widget.profile.avatarUrl != null);

  String get _photoStatus {
    if (_removePhoto) return 'Photo will be removed';
    if (_newPhoto != null) return 'New photo selected';
    return widget.profile.avatarUrl == null ? 'Add a photo' : 'Change photo';
  }

  Future<void> _changePhoto() async {
    if (_isPicking || widget.pickPhoto == null) return;
    final choice = await showPhotoSheet(
      context,
      hasPhoto: _hasPhoto,
      canTakePhoto: !kIsWeb,
    );
    if (choice == null || !mounted) return;
    if (choice == PhotoChoice.remove) {
      setState(() {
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

  Widget _topBar({double? contentMaxWidth}) {
    return AppTopBar(
      title: 'Edit profile',
      onBack: _isSaving ? () {} : () => context.go(AppRoutes.profile),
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
      premium: widget.profile.plan == Plan.premium,
      canChange: widget.pickPhoto != null,
      onTap: _isSaving ? null : _changePhoto,
    );
  }

  Widget _identity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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

class _PhotoRing extends StatelessWidget {
  const _PhotoRing({
    required this.image,
    this.premium = false,
    required this.canChange,
    required this.onTap,
  });

  final ImageProvider? image;

  final bool premium;

  final bool canChange;

  final VoidCallback? onTap;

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
            child: AppTappable(
              onTap: onTap,
              borderRadius: BorderRadius.circular(_ringSize / 2),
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

class _PrivacyOverview extends StatelessWidget {
  const _PrivacyOverview();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'PRIVACY ARCHITECTURE',
          style: AppText.body12Medium.copyWith(
            letterSpacing: 0.8,
            color: AppColors.accentCyan,
          ),
        ),
        const SizedBox(height: 4),
        Text('Information access layers', style: AppText.body14Medium),
      ],
    );
  }
}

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

  final bool isSaving;

  final String? problem;

  final VoidCallback onPressed;

  final bool sticky;

  final double side;

  final double? buttonMaxWidth;

  @override
  Widget build(BuildContext context) {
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
