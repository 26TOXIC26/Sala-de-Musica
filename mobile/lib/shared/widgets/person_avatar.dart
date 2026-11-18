import 'package:flutter/material.dart';

import 'app_avatar.dart';
import 'profile_link.dart';

class PersonAvatar extends StatelessWidget {
  const PersonAvatar({
    super.key,
    required this.name,
    required this.size,
    this.image,
    this.userId,
    this.premium = false,
  });

  final String name;

  final double size;

  final ImageProvider? image;

  final String? userId;

  final bool premium;

  @override
  Widget build(BuildContext context) {
    final avatar = ExcludeSemantics(
      child: AppAvatar(size: size, image: image, premium: premium),
    );
    final id = userId;
    if (id == null || id.isEmpty) return avatar;
    return ProfileLink(userId: id, label: 'Profile of $name', child: avatar);
  }
}
