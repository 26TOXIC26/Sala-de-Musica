import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/theme/app_layout.dart';
import '../../shared/widgets/app_top_bar.dart';

class AccountPageFrame extends StatelessWidget {
  const AccountPageFrame({
    super.key,
    this.title,
    this.onBack,
    required this.phoneTopGap,
    this.controller,
    required this.child,
  });

  final String? title;

  final VoidCallback? onBack;

  final double phoneTopGap;

  final ScrollController? controller;

  final Widget child;

  static const double bottomGap = 32;

  static const double shortGap = 16;

  static const Alignment upperThird = Alignment(0, -1 / 3);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (WindowSize.forWidth(width).isCompact) return _phone();
        if (AppLayout.isShort(MediaQuery.sizeOf(context).height)) {
          return _low(width);
        }
        return _wide(width);
      },
    );
  }

  Widget? _bar({double? contentMaxWidth}) {
    final title = this.title;
    if (title == null) return null;
    return AppTopBar(
      title: title,
      onBack: onBack,
      contentMaxWidth: contentMaxWidth,
    );
  }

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
