/// A new playlist, ready to send with `POST playlists/` (the sheet *New playlist*).
///
/// It holds what the backend wants, with the names of the backend. The creator becomes
/// the owner of the playlist.
class NewPlaylist {
  const NewPlaylist({
    required this.title,
    this.description = '',
    this.isPublic = true,
    this.requiresLicense = false,
  });

  final String title;
  final String description;

  /// `true`: anybody can find and open the playlist. `false`: only its members.
  final bool isPublic;

  /// The license *only invited members can edit*. Without it, everybody who can see the
  /// playlist can edit it.
  final bool requiresLicense;

  /// The body of `POST playlists/`. The words are sent without the spaces around them,
  /// and a description with no words is left out.
  Map<String, Object?> toJson() {
    final note = description.trim();
    return {
      'title': title.trim(),
      if (note.isNotEmpty) 'description': note,
      'is_public': isPublic,
      'requires_license': requiresLicense,
    };
  }
}
