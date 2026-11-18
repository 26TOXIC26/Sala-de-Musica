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

  bool get isEmpty =>
      title == null &&
      description == null &&
      isPublic == null &&
      requiresLicense == null;

  Map<String, Object?> toJson() => {
    if (title != null) 'title': title!.trim(),
    if (description != null) 'description': description!.trim(),
    if (isPublic != null) 'is_public': isPublic,
    if (requiresLicense != null) 'requires_license': requiresLicense,
  };
}
