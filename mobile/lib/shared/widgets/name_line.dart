import 'package:flutter/material.dart';

import 'profile_link.dart';

/// A line of words with the name of a person in it, for example *Hosted by Maya*. With a
/// [userId] the name is a link (cyan, see [linkNameStyle]) and a tap on the line opens the
/// profile of that person ([ProfileLink]). Without one it is the plain line that it always
/// was: the same [Text], so a page that does not know the id yet changes nothing.
///
/// ```dart
/// NameLine(
///   before: 'Hosted by ',
///   name: event.creatorName,
///   userId: event.creatorId,
///   style: AppText.body12.copyWith(color: AppColors.textSoft),
/// )
/// ```
///
/// [style] is the style of the whole line (the name takes it and changes the color and the
/// weight). The line has one row and ends with `…` when it is too long.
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

  /// The name of the person.
  final String name;

  /// The style of the line.
  final TextStyle style;

  /// The words before the name (with their space: `'Hosted by '`).
  final String before;

  /// The words after the name (with their space: `' invited you'`).
  final String after;

  /// The id of the person, or `null` when it is not known (then the line is plain).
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
