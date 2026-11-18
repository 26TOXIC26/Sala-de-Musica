const int minPasswordLength = 8;

const int maxDisplayNameLength = 150;

String? displayNameError(String text) {
  final name = text.trim();
  if (name.isEmpty) {
    return 'Write your name.';
  }
  if (name.runes.length > maxDisplayNameLength) {
    return 'Use $maxDisplayNameLength characters or fewer.';
  }
  return null;
}

const int maxPlaylistTitleLength = 200;

String? playlistTitleError(String text) {
  final title = text.trim();
  if (title.isEmpty) {
    return 'Give your playlist a name.';
  }
  if (title.runes.length > maxPlaylistTitleLength) {
    return 'Use $maxPlaylistTitleLength characters or fewer.';
  }
  return null;
}

const int maxGenreNameLength = 30;

const int maxGenres = 20;

String? genreNameError(String text, List<String> existing) {
  final name = text.trim();
  if (name.isEmpty) {
    return 'Write a genre name.';
  }
  if (name.runes.length > maxGenreNameLength) {
    return 'Use $maxGenreNameLength characters or fewer.';
  }
  final lower = name.toLowerCase();
  if (existing.any((genre) => genre.toLowerCase() == lower)) {
    return 'You already have this genre.';
  }
  if (existing.length >= maxGenres) {
    return 'You can have $maxGenres genres at most.';
  }
  return null;
}

final RegExp _emailShape = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

String? emailError(String text) {
  final email = text.trim();
  if (email.isEmpty) {
    return 'Write your email address.';
  }
  if (!_emailShape.hasMatch(email)) {
    return 'This is not a valid email address.';
  }
  return null;
}

String? loginPasswordError(String text) {
  if (text.trim().isEmpty) {
    return 'Write your password.';
  }
  return null;
}

String? currentPasswordError(String text) {
  if (text.trim().isEmpty) {
    return 'Write your current password.';
  }
  return null;
}

String? resetCodeError(String text) {
  if (text.trim().isEmpty) {
    return 'Write the code from the email.';
  }
  return null;
}

String? confirmPasswordError(String text, String password) {
  if (text.trim() != password.trim()) {
    return 'The passwords do not match.';
  }
  return null;
}

String? passwordError(String text) {
  if (text.trim().runes.length < minPasswordLength) {
    return 'Use at least $minPasswordLength characters.';
  }
  return null;
}
