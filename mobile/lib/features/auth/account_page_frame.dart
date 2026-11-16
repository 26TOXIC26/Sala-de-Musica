import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/theme/app_layout.dart';
import '../../shared/widgets/app_top_bar.dart';

/// The frame of the account pages (Log in, Register, Verify email, Forgot
/// password, Reset password, Password updated): the top bar, and under it the
/// content of the page, which scrolls. The page *Can't reach the server* uses
/// it too, without the bar.
///
/// It follows the width of the page (bonus VI.1):
///
/// - **A phone** (a page under 600 pixels wide): the frame of Figma. The bar is
///   at the top, and the content is 20 pixels from the sides and [phoneTopGap]
///   under the bar.
/// - **A wider window**: the content keeps the width of a form
///   (`AppLayout.accountMaxWidth`) in the middle, and the back button of the bar
///   stands at its left edge. The page still scrolls on the whole width (the
///   wheel of the mouse works everywhere and the scroll bar is at the edge of the
///   window). The content sits in the upper part of the free room: a third of it
///   above and two thirds under it, where the eye looks first. (There is no card
///   behind the form: its fill would hide the Google button and the fields, which
///   have the colors of the cards.)
/// - **A low window** (a phone held sideways, `AppLayout.isShort`): there is no
///   room to lose. The big gap of Figma becomes [shortGap], and the bar scrolls
///   away with the content, so the keyboard leaves more room to the fields.
class AccountPageFrame extends StatelessWidget {
  const AccountPageFrame({
    super.key,
    this.title,
    this.onBack,
    required this.phoneTopGap,
    this.controller,
    required this.child,
  });

  /// The title of the top bar. `null`: the page has no top bar.
  final String? title;

  /// What the back button of the bar does. `null`: no back button.
  final VoidCallback? onBack;

  /// The space above the content on a phone (under the bar). Figma gives each
  /// page its own: 32 to 210 pixels.
  final double phoneTopGap;

  /// Moves the content up and down. A page that goes back to the top to show a
  /// banner gives its own.
  final ScrollController? controller;

  /// The content of the page, usually a `Column`.
  final Widget child;

  /// The space under the content (Figma: 32). On a wide window it is above the
  /// content too, when the content is higher than the window.
  static const double bottomGap = 32;

  /// The space above the content on a low window, instead of the big gap of
  /// Figma.
  static const double shortGap = 16;

  /// Where the content sits on a high window: a third of the free room above
  /// it, two thirds under it.
  static const Alignment upperThird = Alignment(0, -1 / 3);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (WindowSize.forWidth(width).isCompact) return _phone();
        // The height of the window, not of the page: the keyboard makes the
        // page lower, and the layout must not change while the user types.
        if (AppLayout.isShort(MediaQuery.sizeOf(context).height)) {
          return _low(width);
        }
        return _wide(width);
      },
    );
  }

  /// The bar of the page, or `null` when it has none. [contentMaxWidth] puts
  /// the back button at the edge of the content column (see `AppTopBar`).
  Widget? _bar({double? contentMaxWidth}) {
    final title = this.title;
    if (title == null) return null;
    return AppTopBar(
      title: title,
      onBack: onBack,
      contentMaxWidth: contentMaxWidth,
    );
  }

  /// The frame of Figma: the bar, and the content that scrolls under it.
  Widget _phone() {
    final scroll = SingleChildScrollView(
      controller: controller,
      padding: EdgeInsets.fromLTRB(20, phoneTopGap, 20, bottomGap),
      child: child,
    );
    final bar = _bar();
    if (bar == null) return scroll;
    return Column(
      children: [
        bar,
        Expanded(child: scroll),
      ],
    );
  }

  /// A wide and high window: the bar stays at the top, and the content column
  /// sits in the upper third of the room under it.
  Widget _wide(double width) {
    final side = AppLayout.sideInset(
      width,
      maxWidth: AppLayout.accountMaxWidth,
    );
    final scroll = LayoutBuilder(
      builder: (context, viewport) {
        return SingleChildScrollView(
          controller: controller,
          padding: EdgeInsets.symmetric(horizontal: side, vertical: bottomGap),
          child: ConstrainedBox(
            // As high as the room (without the two gaps), so the content can
            // sit in it. A higher content makes the page scroll, as on a phone.
            constraints: BoxConstraints(
              minHeight: math.max(0, viewport.maxHeight - 2 * bottomGap),
            ),
            child: Align(alignment: upperThird, child: child),
          ),
        );
      },
    );
    final bar = _bar(contentMaxWidth: AppLayout.accountMaxWidth);
    if (bar == null) return scroll;
    return Column(
      children: [
        bar,
        Expanded(child: scroll),
      ],
    );
  }

  /// A wide but low window: the bar and the content in one column that scrolls,
  /// with a small gap between them.
  Widget _low(double width) {
    final side = AppLayout.sideInset(
      width,
      maxWidth: AppLayout.accountMaxWidth,
    );
    final bar = _bar(contentMaxWidth: AppLayout.accountMaxWidth);
    return SingleChildScrollView(
      controller: controller,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?bar,
          Padding(
            padding: EdgeInsets.fromLTRB(side, shortGap, side, bottomGap),
            child: child,
          ),
        ],
      ),
    );
  }
}
