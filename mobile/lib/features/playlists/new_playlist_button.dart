import 'package:flutter/material.dart';

import 'library_cyan_button.dart';

class NewPlaylistButton extends StatelessWidget {
  const NewPlaylistButton({super.key, this.onPressed});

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
