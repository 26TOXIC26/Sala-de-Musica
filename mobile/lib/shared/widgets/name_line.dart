import 'package:flutter/material.dart';

import 'profile_link.dart';

class NameLine extends StatelessWidget {
  const NameLine({
    super.key,
    required this.name,
    required this.style,
    this.before = '',
    this.after = '',
    this.userId,
    this.maxLines = 1,
  });

  final String name;

  final TextStyle style;

  final String before;

  final String after;

  final String? userId;

  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final id = userId;
    if (id == null || id.isEmpty) {
      return Text(
        '$before$name$after',
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }
    return ProfileLink(
      userId: id,
      child: Text.rich(
        TextSpan(
          style: style,
          children: [
            if (before.isNotEmpty) TextSpan(text: before),
            TextSpan(text: name, style: linkNameStyle(style)),
            if (after.isNotEmpty) TextSpan(text: after),
          ],
        ),
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
