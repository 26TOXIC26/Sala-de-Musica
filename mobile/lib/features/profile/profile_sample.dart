import 'package:flutter/painting.dart';

/// The person that the Profile page shows **until it is live** (mini phase 2.8):
/// the sample of the Figma frame "Music Room — Listener Profile" (`1:1569`).
///
/// Nothing here comes from the backend. Phase 2.8 replaces it with the data of
/// `GET users/me/`, and then this file (and the two sample pictures in
/// `assets/images/`) goes away.
class ProfileSample {
  // Nobody makes an object of this class: it only holds the sample.
  ProfileSample._();

  static const String name = 'Maya Lin';

  static const String bio =
      '“Sound designer & selector based in Brooklyn. Curating late night '
      'vinyl & democratic listening sessions.”';

  /// Figma has no text for this layer (its card shows the recent rooms, which
  /// the backend does not have): a sample, like the bio.
  static const String friendsOnlyBio =
      'Crate-digging at my place on Sundays. Bring a record to swap.';

  /// The same for the private notes (Figma shows the connected devices there).
  static const String privateNotes =
      'Set list ideas for the rooftop night. Backup playlist: late night soul.';

  /// The email as the *Private Vault* shows it: the first letter, then stars.
  static const String maskedEmail = 'm***@studio.cc';

  static const List<String> genres = [
    'Soul',
    'Neo-Psychedelia',
    'Japanese City Pop',
    'Deep House',
  ];

  /// The big picture (the card of the Profile page).
  static const ImageProvider photo = AssetImage(
    'assets/images/profile_sample.jpg',
  );

  /// The small picture of the header (Figma has another file for it, with the
  /// face closer).
  static const ImageProvider smallPhoto = AssetImage(
    'assets/images/profile_sample_small.jpg',
  );
}
