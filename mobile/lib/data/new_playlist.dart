class NewPlaylist {
  const NewPlaylist({
    required this.title,
    this.description = '',
    this.isPublic = true,
    this.requiresLicense = false,
  });

  final String title;
  final String description;

  final bool isPublic;

  final bool requiresLicense;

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
