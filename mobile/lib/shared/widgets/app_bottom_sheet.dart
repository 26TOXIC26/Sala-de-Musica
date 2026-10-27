import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'app_top_bar.dart';

/// Opens a bottom sheet over the page, and waits until it is closed.
///
/// It gives back what the sheet closed with (`Navigator.pop(context, value)`), or
/// `null` when the user closed it with the arrow, the dimmed page, the back
/// button or a swipe down. The look of the sheet itself (the card color, the
/// round top corners, the dimmed page behind it) is in the theme
/// (`AppTheme.bottomSheetTheme`).
///
/// ```dart
/// final changed = await showAppBottomSheet<bool>(
///   context: context,
///   builder: (context) => const ChangePasswordSheet(),
/// );
/// ```
///
/// [topGap] keeps that many pixels of the page visible above a tall sheet (Figma:
/// the track search sheet starts 100 pixels from the top).
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  double? topGap,
}) {
  return showModalBottomSheet<T>(
    context: context,
    // Without it Flutter keeps a sheet under 9/16 of the screen high.
    isScrollControlled: true,
    // The sheet stops under the status bar of the phone.
    useSafeArea: true,
    // The sheet covers the whole screen, the bottom bar of the tabs too (Figma draws no bar
    // under a sheet). Without this, a sheet that opens over a tab stays under the bar.
    useRootNavigator: true,
    // With [topGap] the sheet is never higher than the screen minus that gap (the
    // track search: 100 pixels of the page stay visible above it).
    constraints: topGap == null
        ? null
        : BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height - topGap),
    builder: builder,
  );
}

/// What a bottom sheet is made of: the small handle, the top bar with the title
/// and an arrow that closes the sheet, and the [child] under it.
///
/// Figma: the component "Bottom sheet" (390 wide). The sheet is as wide as the
/// space it has, as high as its content, and **at least [minHeight] pixels
/// high**: Figma gives 644 to Change password and 744 to the other sheets. When
/// the screen is shorter than that, or the keyboard is open, the sheet stops
/// where the room stops and the content scrolls.
///
/// ```dart
/// AppBottomSheet(
///   title: 'Change password',
///   minHeight: 644,
///   child: Column(children: [...]),
/// )
/// ```
///
/// Use it as the widget that a [showAppBottomSheet] builds.
class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    super.key,
    required this.title,
    required this.minHeight,
    required this.child,
    this.onClose,
    this.trailing,
    this.contentPadding = const EdgeInsets.fromLTRB(20, 24, 20, 32),
    this.footer,
    this.footerPadding = const EdgeInsets.fromLTRB(20, 8, 20, 32),
  });

  /// The name of the sheet, in the top bar.
  final String title;

  /// The smallest height of the sheet, in pixels.
  final double minHeight;

  /// What is under the top bar. It already has the space of Figma around it: 24
  /// above, 20 at the sides and 32 under (see [contentPadding]).
  final Widget child;

  /// The space around the [child]. Most sheets have 24 above it; the track search
  /// has 12 (Figma: the Content of `17:49452`).
  final EdgeInsets contentPadding;

  /// What the arrow on the left does. `null` closes the sheet (`maybePop`, so a
  /// sheet that must not close for now, with a `PopScope`, stays).
  final VoidCallback? onClose;

  /// A widget on the right of the top bar, for example `TopBarProfileButton`.
  final Widget? trailing;

  /// A part under the [child] that **does not scroll**: it stays at the bottom of the
  /// sheet while the [child] scrolls (the button *Send invites* of Invite friends; Figma
  /// calls it *Sticky invite action*). `null`: nothing.
  final Widget? footer;

  /// The space around the [footer].
  final EdgeInsets footerPadding;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Padding(
      // The keyboard covers the bottom of the screen: the sheet goes up with it.
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        // Not lower than Figma's. When the room is smaller than this, the room
        // wins (the parent's biggest height is stronger than this one).
        constraints: BoxConstraints(minHeight: minHeight),
        child: Padding(
          // Figma: 12 above the handle, and 24 under the content (the line of the
          // home button of the phone comes on top of that).
          padding: EdgeInsets.only(top: 12, bottom: 24 + media.padding.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Handle(),
              const SizedBox(height: 6),
              // Figma: the Top bar with the arrow that goes down.
              AppTopBar(
                title: title,
                onBack: onClose ?? () => Navigator.of(context).maybePop(),
                backIconAsset: 'assets/icons/chevron_down.svg',
                backLabel: 'Close',
                trailing: trailing,
              ),
              const SizedBox(height: 6),
              Flexible(
                child: SingleChildScrollView(
                  padding: contentPadding,
                  child: child,
                ),
              ),
              if (footer != null)
                Padding(padding: footerPadding, child: footer),
            ],
          ),
        ),
      ),
    );
  }
}

/// The small bar at the top of a sheet (40 x 4, half see-through): it shows that
/// the sheet can be pulled down.
class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 40,
        height: 4,
        child: DecoratedBox(
          decoration: BoxDecoration(
            // Figma: the soft text color at 50%.
            color: AppColors.textSoft.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
    );
  }
}
