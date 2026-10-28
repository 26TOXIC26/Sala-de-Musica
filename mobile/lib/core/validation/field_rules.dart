// The rules for what a user types in a form.
//
// Each rule gets the text of a field and returns the problem as a short
// sentence, or `null` when the text is fine. They are plain functions, so they
// are easy to test.
//
// These are quick checks on the phone: they save a trip to the server for a
// mistake that we can see at once. The backend checks again and has the last
// word (for example, it also knows if the email is already used).

/// A password needs at least this many characters. The backend says the same
/// (`min_length=8`).
const int minPasswordLength = 8;

/// The backend keeps a display name of 150 characters at most.
const int maxDisplayNameLength = 150;

/// The name that the other users see. It must not be empty, and it has at most
/// [maxDisplayNameLength] characters (the backend says the same).
///
/// Spaces around the name do not count (the backend ignores them too).
String? displayNameError(String text) {
  final name = text.trim();
  if (name.isEmpty) {
    return 'Write your name.';
  }
  // `runes` counts what a person sees as one character, like the backend does.
  if (name.runes.length > maxDisplayNameLength) {
    return 'Use $maxDisplayNameLength characters or fewer.';
  }
  return null;
}

/// The backend keeps the title of a playlist at 200 characters at most.
const int maxPlaylistTitleLength = 200;

/// The title of a new playlist. It must not be empty, and it has at most
/// [maxPlaylistTitleLength] characters (the backend says the same). Spaces around the
/// title do not count (the app sends it without them).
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

/// The backend keeps a picture address of 200 characters at most.
const int maxAvatarLinkLength = 200;

/// The picture address of the Edit profile page. It can be empty (no picture).
/// If it is written, it must be a web address: `http://` or `https://` and a
/// host, with no space inside.
///
/// The backend has the same rule (gap G20: it accepted `ftp://...` before).
/// Spaces around do not count.
String? avatarLinkError(String text) {
  final link = text.trim();
  if (link.isEmpty) {
    return null;
  }
  if (link.runes.length > maxAvatarLinkLength) {
    return 'Use $maxAvatarLinkLength characters or fewer.';
  }
  final address = Uri.tryParse(link);
  final isWebAddress =
      address != null &&
      !link.contains(RegExp(r'\s')) &&
      (address.scheme == 'http' || address.scheme == 'https') &&
      address.host.isNotEmpty;
  if (!isWebAddress) {
    return 'Write a web address that starts with http:// or https://.';
  }
  return null;
}

/// A genre name has at most this many characters (the chip must stay small).
const int maxGenreNameLength = 30;

/// A user has at most this many genres: the backend refuses more (gap G20).
const int maxGenres = 20;

/// The name of a new genre (the sheet *Add genre*): it must be written, it must
/// be short, and the user must not have it yet ([existing] are the genres that
/// the user has; the case does not matter).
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

/// The shape of an email: something, `@`, something, a dot, and at least two
/// letters at the end. No space anywhere.
///
/// This is only the shape. It does not know if the mailbox exists, and it
/// accepts a few things that the backend will refuse. That is fine: the
/// backend has the last word.
final RegExp _emailShape = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

/// The email must be written, and look like an email.
///
/// Spaces around the email do not count.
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

/// The password of the Log in page: it must be written. Nothing more: an old
/// account may have another rule, and the backend says if it is wrong.
///
/// Spaces around do not count (the backend removes them).
String? loginPasswordError(String text) {
  if (text.trim().isEmpty) {
    return 'Write your password.';
  }
  return null;
}

/// The current password of the Change password sheet: it must be written. Nothing
/// more: the backend knows if it is right.
///
/// Spaces around do not count (the backend removes them).
String? currentPasswordError(String text) {
  if (text.trim().isEmpty) {
    return 'Write your current password.';
  }
  return null;
}

/// The code of the Reset password page: it must be written. Nothing more: the
/// backend knows if it is right. Spaces around it do not count (a paste can bring
/// them, and the backend removes them).
String? resetCodeError(String text) {
  if (text.trim().isEmpty) {
    return 'Write the code from the email.';
  }
  return null;
}

/// The second password of the Reset password page must be the same as the first
/// one ([password]). Spaces at the start and the end do not count (the backend
/// removes them from the password).
String? confirmPasswordError(String text, String password) {
  if (text.trim() != password.trim()) {
    return 'The passwords do not match.';
  }
  return null;
}

/// The password must have at least [minPasswordLength] characters.
///
/// Spaces at the start and at the end do not count: the backend removes them
/// before it counts (we tried it). So `1234567 ` is only 7 characters, and 8
/// spaces are nothing. Spaces inside the password count.
///
/// `runes` counts what a person sees as one character, so an emoji is 1 and
/// not 2. The backend counts the same way.
String? passwordError(String text) {
  if (text.trim().runes.length < minPasswordLength) {
    return 'Use at least $minPasswordLength characters.';
  }
  return null;
}
