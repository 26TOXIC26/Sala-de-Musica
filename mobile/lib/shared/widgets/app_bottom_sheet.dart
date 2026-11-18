import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import 'app_top_bar.dart';

Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  double? topGap,
}) {
  final look = SheetLook.forWindow(MediaQuery.sizeOf(context));
  if (look == SheetLook.dialog) {
    return showDialog<T>(
      context: context,
      useRootNavigator: true,
      barrierColor: AppColors.overlayDimmed,
      builder: (context) => AppSheetDialog(
        child: SheetLookScope(look: look, child: builder(context)),
      ),
    );
  }
  final low = look == SheetLook.lowBottomSheet;
  final gap = low ? null : topGap;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    constraints: gap == null
        ? null
        : BoxConstraints(
            maxWidth: AppLayout.sheetMaxWidth,
            maxHeight: MediaQuery.sizeOf(context).height - gap,
          ),
    builder: (context) => SheetLookScope(look: look, child: builder(context)),
  );
}

enum SheetLook {
  bottomSheet,

  lowBottomSheet,

  dialog;

  static SheetLook forWindow(Size size) {
    final width = WindowSize.forWidth(size.width);
    if (width.isCompact) return bottomSheet;
    if (AppLayout.isShort(size.height)) return lowBottomSheet;
    if (width.atLeast(WindowSize.expanded)) return dialog;
    return bottomSheet;
  }
}

class SheetLookScope extends InheritedWidget {
  const SheetLookScope({super.key, required this.look, required super.child});

  final SheetLook look;

  static SheetLook of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<SheetLookScope>()?.look ??
        SheetLook.bottomSheet;
  }

  @override
  bool updateShouldNotify(SheetLookScope oldWidget) => oldWidget.look != look;
}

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

  final String title;

  final double minHeight;

  final Widget child;

  final EdgeInsets contentPadding;

  final VoidCallback? onClose;

  final Widget? trailing;

  final Widget? footer;

  final EdgeInsets footerPadding;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final look = SheetLookScope.of(context);
    final dialog = look == SheetLook.dialog;
    final topBar = AppTopBar(
      title: title,
      onBack: onClose ?? () => Navigator.of(context).maybePop(),
      backIconAsset: dialog
          ? 'assets/icons/x_16.svg'
          : 'assets/icons/chevron_down.svg',
      backLabel: 'Close',
      trailing: trailing,
    );
    if (look == SheetLook.lowBottomSheet) {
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
        topBar,
        const SizedBox(height: 6),
        Flexible(
          child: SingleChildScrollView(padding: contentPadding, child: child),
        ),
        if (footer != null)
          Padding(
            padding: dialog
                ? footerPadding.copyWith(bottom: 24)
                : footerPadding,
            child: footer,
          ),
      ],
    );
    if (dialog) {
      return Padding(padding: const EdgeInsets.only(top: 12), child: column);
    }
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Padding(
          padding: EdgeInsets.only(top: 12, bottom: 24 + media.padding.bottom),
          child: column,
        ),
      ),
    );
  }
}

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
            color: AppColors.textSoft.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
    );
  }
}
