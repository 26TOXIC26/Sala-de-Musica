import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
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
///
/// The same sheet adapts to the window (bonus VI.1, see [SheetLook]):
/// - a phone: the bottom sheet of Figma;
/// - a tablet held upright: the same bottom sheet, at most
///   [AppLayout.sheetMaxWidth] wide, in the middle;
/// - a phone held sideways (wide but low): the bottom sheet takes the whole height
///   and its top bar scrolls with the content, so the keyboard always leaves room;
/// - a big tablet or a computer: a window in the middle of the screen (a dialog),
///   at most [AppLayout.dialogMaxWidth] wide, with a cross that closes it.
/// The caller does not change: it gets the same value back.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  double? topGap,
}) {
  final look = SheetLook.forWindow(MediaQuery.sizeOf(context));
  if (look == SheetLook.dialog) {
    return showDialog<T>(
      context: context,
      // Over the whole window, the side bar of the tabs too.
      useRootNavigator: true,
      barrierColor: AppColors.overlayDimmed,
      builder: (context) => AppSheetDialog(
        child: SheetLookScope(look: look, child: builder(context)),
      ),
    );
  }
  final low = look == SheetLook.lowBottomSheet;
  // On a low window the sheet may take the whole height: the gap would leave too
  // little room for the content.
  final gap = low ? null : topGap;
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
    // track search: 100 pixels of the page stay visible above it). On a wide
    // window the sheet is never wider than [AppLayout.sheetMaxWidth] (the theme
    // says it too, but these constraints replace the ones of the theme).
    constraints: gap == null
        ? null
        : BoxConstraints(
            maxWidth: AppLayout.sheetMaxWidth,
            maxHeight: MediaQuery.sizeOf(context).height - gap,
          ),
    builder: (context) => SheetLookScope(look: look, child: builder(context)),
  );
}

/// How [showAppBottomSheet] shows a sheet in a window of a given size.
enum SheetLook {
  /// A bottom sheet (a phone, or a tablet held upright): the look of Figma.
  bottomSheet,

  /// A bottom sheet on a wide but low window (a phone held sideways, less than
  /// [AppLayout.shortHeight] high): no handle, and the top bar scrolls with the
  /// content.
  lowBottomSheet,

  /// A window in the middle of the screen: a big tablet or a computer
  /// ([WindowSize.expanded] and wider, and not low).
  dialog;

  /// The look for a window of [size]. A phone always gets the bottom sheet of
  /// Figma, whatever its height.
  static SheetLook forWindow(Size size) {
    final width = WindowSize.forWidth(size.width);
    if (width.isCompact) return bottomSheet;
    if (AppLayout.isShort(size.height)) return lowBottomSheet;
    if (width.atLeast(WindowSize.expanded)) return dialog;
    return bottomSheet;
  }
}

/// Tells an [AppBottomSheet] how it is shown ([showAppBottomSheet] puts it above
/// the sheet). Without it the sheet is a bottom sheet.
class SheetLookScope extends InheritedWidget {
  const SheetLookScope({super.key, required this.look, required super.child});

  final SheetLook look;

  /// The look of the nearest scope, or [SheetLook.bottomSheet].
  static SheetLook of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<SheetLookScope>()?.look ??
        SheetLook.bottomSheet;
  }

  @override
  bool updateShouldNotify(SheetLookScope oldWidget) => oldWidget.look != look;
}

/// The window in the middle of the screen that holds a sheet on a big tablet or
/// a computer: the card color, round corners of 24, at most
/// [AppLayout.dialogMaxWidth] wide, as high as its content (and never higher than
/// the window minus 24 on each side). The keyboard pushes it up by itself.
class AppSheetDialog extends StatelessWidget {
  const AppSheetDialog({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surfaceCard,
      surfaceTintColor: AppColors.surfaceTransparent,
      shadowColor: AppColors.surfaceTransparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppLayout.dialogMaxWidth),
        child: child,
      ),
    );
  }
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
/// Use it as the widget that a [showAppBottomSheet] builds. It follows how the
/// sheet is shown ([SheetLook]): in a dialog it has no handle and no minimum
/// height, and a cross closes it; on a low window its top bar and its [footer]
/// scroll with the content.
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
    final look = SheetLookScope.of(context);
    final dialog = look == SheetLook.dialog;
    final topBar = AppTopBar(
      title: title,
      onBack: onClose ?? () => Navigator.of(context).maybePop(),
      // A sheet goes down; a window in the middle of the screen is closed.
      backIconAsset: dialog
          ? 'assets/icons/x_16.svg'
          : 'assets/icons/chevron_down.svg',
      backLabel: 'Close',
      trailing: trailing,
    );
    if (look == SheetLook.lowBottomSheet) {
      // A low window (a phone held sideways), maybe with the keyboard open:
      // everything scrolls together, so nothing can be pushed out of the sheet.
      return Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: SingleChildScrollView(
          padding: EdgeInsets.only(top: 8, bottom: 16 + media.padding.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              topBar,
              Padding(padding: contentPadding, child: child),
              if (footer != null)
                Padding(padding: footerPadding, child: footer),
            ],
          ),
        ),
      );
    }
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!dialog) ...[const _Handle(), const SizedBox(height: 6)],
        // Figma: the Top bar with the arrow that goes down.
        topBar,
        const SizedBox(height: 6),
        Flexible(
          child: SingleChildScrollView(padding: contentPadding, child: child),
        ),
        if (footer != null)
          Padding(
            // In a dialog nothing (a home line, a screen edge) comes under the
            // button: the 32 of a phone sheet would leave a tall empty strip.
            padding: dialog
                ? footerPadding.copyWith(bottom: 24)
                : footerPadding,
            child: footer,
          ),
      ],
    );
    if (dialog) {
      // The dialog moves up for the keyboard by itself, and it is as high as its
      // content: the minimum height of a phone sheet means nothing there. The
      // content and the footer already keep their own room at the bottom.
      return Padding(padding: const EdgeInsets.only(top: 12), child: column);
    }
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
          child: column,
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
