import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../core/api/api_exception.dart';
import '../../core/validation/field_rules.dart';
import '../../data/playlist.dart';
import '../../data/playlist_changes.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/premium_banner.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/primary_button.dart';
import '../auth/form_input.dart';
import '../profile/my_profile_button.dart';
import 'playlist_permissions_card.dart';

Future<void> showPlaylistSettingsSheet(
  BuildContext context, {
  required Playlist playlist,
  required Future<void> Function(PlaylistChanges changes) onSave,
}) {
  return showAppBottomSheet<void>(
    context: context,
    builder: (context) =>
        PlaylistSettingsSheet(playlist: playlist, onSave: onSave),
  );
}

class PlaylistSettingsSheet extends StatefulWidget {
  const PlaylistSettingsSheet({
    super.key,
    required this.playlist,
    required this.onSave,
  });

  final Playlist playlist;

  final Future<void> Function(PlaylistChanges changes) onSave;

  @override
  State<PlaylistSettingsSheet> createState() => _PlaylistSettingsSheetState();
}

class _PlaylistSettingsSheetState extends State<PlaylistSettingsSheet> {
  final _title = FormInput(playlistTitleError);
  late final TextEditingController _description;

  late bool _isPublic;
  late bool _onlyInvitedCanEdit;

  bool _isLoading = false;

  String? _problemMessage;

  bool _premiumNeeded = false;

  @override
  void initState() {
    super.initState();
    final playlist = widget.playlist;
    _title.controller.text = playlist.title;
    _description = TextEditingController(text: playlist.description);
    _isPublic = playlist.isPublic;
    _onlyInvitedCanEdit = playlist.requiresLicense;
    _title.focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (mounted && !_title.focusNode.hasFocus && !_title.left) {
      setState(() => _title.left = true);
    }
  }

  void _onTitleChanged() {
    setState(() {
      _problemMessage = null;
      _premiumNeeded = false;
      _title.serverError = null;
    });
  }

  PlaylistChanges get _changes {
    final playlist = widget.playlist;
    final title = _title.controller.text;
    final description = _description.text;
    return PlaylistChanges(
      title: title.trim() != playlist.title ? title : null,
      description: description.trim() != playlist.description.trim()
          ? description
          : null,
      isPublic: _isPublic != playlist.isPublic ? _isPublic : null,
      requiresLicense: _onlyInvitedCanEdit != playlist.requiresLicense
          ? _onlyInvitedCanEdit
          : null,
    );
  }

  void _openProfile() {
    if (_isLoading) return;
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.go(AppRoutes.profile);
  }

  Future<void> _save() async {
    if (_isLoading) return;
    final changes = _changes;
    if (changes.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _isLoading = true;
      _problemMessage = null;
      _premiumNeeded = false;
      _title.serverError = null;
    });
    try {
      await widget.onSave(changes);
    } catch (error) {
      if (!mounted) return;
      final problem = ApiException.from(error);
      final about = problem.kind == ApiErrorKind.invalid
          ? problem.fieldErrors['title']
          : null;
      setState(() {
        _isLoading = false;
        if (about != null) {
          _title.serverError = about;
        } else {
          _problemMessage = problem.message;
          _premiumNeeded = problem.premiumRequired;
        }
      });
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isLoading,
      child: AppBottomSheet(
        title: 'Playlist settings',
        minHeight: 744,
        trailing: MyProfileButton(onPressed: _openProfile),
        contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: _title.controller,
              focusNode: _title.focusNode,
              enabled: !_isLoading,
              label: 'Title',
              hintText: 'Name your playlist',
              errorText: _title.message,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _onTitleChanged(),
            ),
            const SizedBox(height: 24),
            AppTextField(
              controller: _description,
              enabled: !_isLoading,
              label: 'Description (optional)',
              hintText: 'Set the mood in a few words…',
              minLines: 3,
              maxLines: 6,
            ),
            const SizedBox(height: 24),
            PlaylistPermissionsCard(
              isPublic: _isPublic,
              onlyInvitedCanEdit: _onlyInvitedCanEdit,
              onPublicChanged: _isLoading
                  ? null
                  : (value) => setState(() => _isPublic = value),
              onOnlyInvitedChanged: _isLoading
                  ? null
                  : (value) => setState(() => _onlyInvitedCanEdit = value),
            ),
            const SizedBox(height: 24),
            if (_problemMessage != null) ...[
              if (_premiumNeeded)
                PremiumBanner(
                  message: _problemMessage!,
                  onSwitched: () => _save(),
                )
              else
                AppBanner(kind: AppBannerKind.error, message: _problemMessage!),
              const SizedBox(height: 20),
            ],
            PrimaryButton(
              label: 'Save changes',
              isLoading: _isLoading,
              onPressed: _title.isValid ? _save : null,
            ),
          ],
        ),
      ),
    );
  }
}
