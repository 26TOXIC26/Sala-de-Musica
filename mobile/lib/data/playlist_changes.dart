/// What the owner changed in the sheet *Playlist settings*, ready to send with
/// `PATCH playlists/{id}/`.
///
/// Only the things that changed are sent: a field that is `null` is left as it is. The
/// words are sent without the spaces around them. A description with no words is sent as an
/// empty text (it clears the description; the backend allows it).
class PlaylistChanges {
  const PlaylistChanges({
    this.title,
    this.description,
    this.isPublic,
    this.requiresLicense,
  });

  final String? title;
  final String? description;
  final bool? isPublic;
  final bool? requiresLicense;

  /// Is there nothing to send?
  bool get isEmpty =>
      title == null &&
      description == null &&
      isPublic == null &&
      requiresLicense == null;

  /// The body of `PATCH playlists/{id}/`, with the names of the backend.
  Map<String, Object?> toJson() => {
    if (title != null) 'title': title!.trim(),
    if (description != null) 'description': description!.trim(),
    if (isPublic != null) 'is_public': isPublic,
    if (requiresLicense != null) 'requires_license': requiresLicense,
  };
}
