import 'package:flutter/material.dart';

import 'library_cyan_button.dart';

/// The cyan button *New Playlist* at the top of the Library.
///
/// Figma: the Button of `1:2103`, 36 high and 131.5 wide: a plus of 10.5 and the words
/// (see [LibraryCyanButton] for the look).
class NewPlaylistButton extends StatelessWidget {
  const NewPlaylistButton({super.key, this.onPressed});

  /// What a tap does. `null` means that it does nothing yet (5.7 opens the sheet).
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return LibraryCyanButton(
      label: 'New Playlist',
      iconAsset: 'assets/icons/plus_11.svg',
      iconSize: const Size(10.5, 10.5),
      onPressed: onPressed,
    );
  }
}
