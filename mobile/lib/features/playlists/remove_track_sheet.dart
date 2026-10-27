import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/secondary_button.dart';

/// Opens the sheet *Remove song* over the editor. [onRemove] takes the song out (it throws
/// when it fails). The sheet gives back `true` when the song was removed, and `null` when
/// the user closed it.
Future<bool?> showRemoveTrackSheet(
  BuildContext context, {
  required String title,
  required String artist,
  required Future<void> Function() onRemove,
}) {
  return showAppBottomSheet<bool>(
    context: context,
    builder: (context) =>
        RemoveTrackSheet(title: title, artist: artist, onRemove: onRemove),
  );
}

/// The menu of the three dots of a song: it says which song it is and has one action,
/// *Remove from playlist*.
///
/// **Figma has no frame for it**, so it is built from the parts of the other sheets: the
/// sheet frame (the handle, the top bar with the arrow that closes it) and the big *danger*
/// button of Settings (*Log out*). The song is told first (the title and the artist), then
/// a sentence that says that everybody in the playlist loses the song, then the button. A
/// problem shows as a red banner above the button, and the sheet stays open so the user can
/// try again or close it.
///
/// While we wait for the backend the sheet cannot be closed with the dimmed page or the
/// back button, and a second tap on the button does nothing.
class RemoveTrackSheet extends StatefulWidget {
  const RemoveTrackSheet({
    super.key,
    required this.title,
    required this.artist,
    required this.onRemove,
  });

  final String title;
  final String artist;
  final Future<void> Function() onRemove;

  @override
  State<RemoveTrackSheet> createState() => _RemoveTrackSheetState();
}

class _RemoveTrackSheetState extends State<RemoveTrackSheet> {
  bool _isLoading = false;
  String? _problem;

  Future<void> _remove() async {
    // A second tap while we wait must not send it twice.
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _problem = null;
    });
    try {
      await widget.onRemove();
    } catch (error) {
      // (A sheet that is gone cannot use `setState`: nothing to do.)
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _problem = ApiException.from(error).message;
      });
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isLoading,
      child: AppBottomSheet(
        title: 'Remove song',
        // Figma has no frame for this sheet: it is as high as its content.
        minHeight: 0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.body14SemiBold.copyWith(
                height: 20 / 14,
                letterSpacing: 0.14,
              ),
            ),
            Text(
              widget.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body12.copyWith(
                color: AppColors.textSoft,
                letterSpacing: 0.12,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'It will be taken out of the playlist for everybody in it.',
              style: AppText.body12.copyWith(
                color: AppColors.textSoft,
                letterSpacing: 0.12,
              ),
            ),
            const SizedBox(height: 24),
            if (_problem != null) ...[
              AppBanner(kind: AppBannerKind.error, message: _problem!),
              const SizedBox(height: 20),
            ],
            SecondaryButton(
              kind: SecondaryButtonKind.danger,
              label: 'Remove from playlist',
              onPressed: _remove,
              isLoading: _isLoading,
            ),
          ],
        ),
      ),
    );
  }
}
