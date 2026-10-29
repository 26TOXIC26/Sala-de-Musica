import 'package:flutter/material.dart';

import 'app_avatar.dart';
import 'profile_link.dart';

/// The round picture of a person ([AppAvatar]). With a [userId] a tap on it opens the
/// profile of that person ([ProfileLink]); without one it is only the picture, as it
/// always was. The picture alone says nothing to a screen reader (not even *image*), so it
/// is hidden from it; with an id it is the button *Profile of Maya*.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({
    super.key,
    required this.name,
    required this.size,
    this.image,
    this.userId,
  });

  /// The name of the person.
  final String name;

  /// The width and the height of the circle.
  final double size;

  /// The picture, or `null` for the person on a dark disc.
  final ImageProvider? image;

  /// The id of the person, or `null` when it is not known.
  final String? userId;

  @override
  Widget build(BuildContext context) {
    final avatar = ExcludeSemantics(
      child: AppAvatar(size: size, image: image),
    );
    final id = userId;
    if (id == null || id.isEmpty) return avatar;
    return ProfileLink(userId: id, label: 'Profile of $name', child: avatar);
  }
}
