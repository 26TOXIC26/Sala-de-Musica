import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';

/// Lets a mouse drag the list inside [child], like a finger does.
///
/// By default Flutter scrolls a list with a mouse only through its wheel, and
/// most wheels do not go sideways: a row of chips or of tabs that scrolls
/// sideways (a narrow window of a computer) could not be moved. Put such a row in
/// this widget. (A list that scrolls up and down does not need it: the wheel
/// moves it.)
class MouseDragScroll extends StatelessWidget {
  const MouseDragScroll({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context)
          .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
      child: child,
    );
  }
}
