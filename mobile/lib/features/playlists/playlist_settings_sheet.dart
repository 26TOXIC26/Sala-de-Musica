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
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/primary_button.dart';
import '../auth/form_input.dart';
import 'playlist_permissions_card.dart';

/// Opens the sheet *Playlist settings* over the editor and waits until the user closes it.
/// [onSave] saves what the owner changed (it throws when it fails).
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

/// The sheet *Playlist settings*: the title, the description and the two switches of the
/// playlist, and a button that saves what changed (`PATCH playlists/{id}/`).
///
/// Figma: "Music Room — Playlist settings" (`17:49986`). It is the sheet *New playlist* (see
/// `NewPlaylistSheet`, `17:49930`) with the values of the playlist and the button *Save
/// changes*; it opens from the gear of the header card of the editor, for the owner only.
///
/// - The fields start with what the playlist has now (*Public playlist* is on for a public
///   playlist, *Only invited people can edit* for a playlist with the license).
/// - The title is needed (the button is pale until it has words; 200 characters at most).
/// - The button sends **only what changed**. With nothing changed it closes the sheet and
///   sends nothing. A refusal of the backend about the title shows under the title; any other
///   problem (no network, a 403) shows an error banner above the button, and the sheet stays.
/// - While we wait for the backend, the sheet cannot be closed with the dimmed page or the
///   back button, and the fields and the switches do nothing.
class PlaylistSettingsSheet extends StatefulWidget {
  const PlaylistSettingsSheet({
    super.key,
    required this.playlist,
    required this.onSave,
  });

  final Playlist playlist;

  /// Saves the changes. It throws an `ApiException` (or anything) when it fails.
  final Future<void> Function(PlaylistChanges changes) onSave;

  @override
  State<PlaylistSettingsSheet> createState() => _PlaylistSettingsSheetState();
}

class _PlaylistSettingsSheetState extends State<PlaylistSettingsSheet> {
  final _title = FormInput(playlistTitleError);
  late final TextEditingController _description;

  late bool _isPublic;
  late bool _onlyInvitedCanEdit;

  /// `true` while we wait for the answer of the backend.
  bool _isLoading = false;

  /// The sentence of a problem that is not about the title. It shows in an error banner.
  String? _problemMessage;

  /// `true` when that problem is *Premium only* (bonus VI.3: *Only invited people can edit*): the
  /// banner then offers *Switch to Premium*, and the changes are sent again when it worked.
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
    // The user left the title. From now on it shows its message (if it has one).
    // `mounted` is false when the sheet is closing: then there is nothing to draw.
    if (mounted && !_title.focusNode.hasFocus && !_title.left) {
      setState(() => _title.left = true);
    }
  }

  /// The user wrote in the title: the banner and the message of the backend are not true
  /// any more, and the big button may change.
  void _onTitleChanged() {
    setState(() {
      _problemMessage = null;
      _premiumNeeded = false;
      _title.serverError = null;
    });
  }

  /// What is different from the playlist now: only that is sent.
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

  /// The profile button of the top bar opens the Profile tab. The sheet is over the whole
  /// app (the root navigator), so it does not go away with the page: it is closed first.
  void _openProfile() {
    // The same rule as for the back button: nothing while we wait.
    if (_isLoading) return;
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.go(AppRoutes.profile);
  }

  /// What the big button does: saves what changed.
  Future<void> _save() async {
    // A second tap while we wait must not send it twice.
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
      // (A sheet that is gone cannot use `setState`: nothing to do.)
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
      // The dimmed page and the back button do nothing while we wait.
      canPop: !_isLoading,
      child: AppBottomSheet(
        title: 'Playlist settings',
        // Figma: the sheet is 744 high at least.
        minHeight: 744,
        trailing: TopBarProfileButton(onPressed: _openProfile),
        // Figma: the content starts 20 under the 6 of the top bar.
        contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // While we wait for the backend the fields are pale.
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
            // Figma has no banner in this sheet. Ours sits right above the button, so it
            // is in sight when the user has just pressed it.
            if (_problemMessage != null) ...[
              if (_premiumNeeded)
                PremiumBanner(
                  message: _problemMessage!,
                  // The user is on Premium now: the same changes are sent again.
                  onSwitched: () => _save(),
                )
              else
                AppBanner(kind: AppBannerKind.error, message: _problemMessage!),
              const SizedBox(height: 20),
            ],
            // `onPressed: null` gives the pale look (Figma draws only the active
            // button). `isLoading` shows a spinner and ignores taps while we wait.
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
