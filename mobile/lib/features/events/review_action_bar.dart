import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

class ReviewActionBar extends StatelessWidget {
  const ReviewActionBar({
    super.key,
    required this.note,
    required this.onEdit,
    this.onLaunch,
    this.launchLabel = 'Launch Room & Open Queue',
    this.isBusy = false,
    this.noteIsError = false,
    this.contentMaxWidth,
    this.oneRow = false,
  });

  static const double oneRowHeight = 76;

  final String note;

  final bool isBusy;

  final bool noteIsError;

  final VoidCallback onEdit;

  final VoidCallback? onLaunch;

  final String launchLabel;

  final double? contentMaxWidth;

  final bool oneRow;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    final actions = ReviewActions(
      note: note,
      noteIsError: noteIsError,
      isBusy: isBusy,
      onEdit: onEdit,
      onLaunch: onLaunch,
      launchLabel: launchLabel,
      oneRow: oneRow,
      noteCentered: !oneRow,
    );
    final maxWidth = contentMaxWidth;
    return DecoratedBox(
      decoration: BoxDecoration(boxShadow: AppShadows.reviewBottomBar),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: ColoredBox(
            color: AppColors.backgroundPage.withValues(alpha: 0.95),
            child: maxWidth == null
                ? Padding(
                    padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + inset.bottom),
                    child: actions,
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final side = AppLayout.sideInset(
                        constraints.maxWidth - inset.horizontal,
                        maxWidth: maxWidth,
                      );
                      return Padding(
                        padding: EdgeInsets.fromLTRB(
                          inset.left + side,
                          12,
                          inset.right + side,
                          16 + inset.bottom,
                        ),
                        child: actions,
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}

class ReviewActions extends StatelessWidget {
  const ReviewActions({
    super.key,
    required this.note,
    required this.onEdit,
    this.onLaunch,
    this.launchLabel = 'Launch Room & Open Queue',
    this.isBusy = false,
    this.noteIsError = false,
    this.noteCentered = true,
    this.oneRow = false,
  });

  static const double oneRowLaunchWidth = 280;

  final String note;

  final bool isBusy;

  final bool noteIsError;

  final bool noteCentered;

  final bool oneRow;

  final VoidCallback onEdit;

  final VoidCallback? onLaunch;

  final String launchLabel;

  @override
  Widget build(BuildContext context) {
    final edit = _EditButton(onPressed: isBusy ? null : onEdit);
    final launch = _LaunchButton(
      label: launchLabel,
      onPressed: isBusy ? null : onLaunch,
      isBusy: isBusy,
    );
    if (oneRow) {
      return Row(
        children: [
          Expanded(
            child: _Note(text: note, isError: noteIsError, centered: false),
          ),
          const SizedBox(width: 8),
          edit,
          const SizedBox(width: 8),
          SizedBox(width: oneRowLaunchWidth, child: launch),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Note(text: note, isError: noteIsError, centered: noteCentered),
        const SizedBox(height: 8),
        Row(
          children: [
            edit,
            const SizedBox(width: 8),
            Expanded(child: launch),
          ],
        ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({
    required this.text,
    required this.isError,
    required this.centered,
  });

  final String text;
  final bool isError;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisAlignment: centered
            ? MainAxisAlignment.center
            : MainAxisAlignment.start,
        children: [
          SizedBox(
            width: 5.73,
            height: 6,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isError ? AppColors.textError : AppColors.statusSuccess,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9.66),
              child: Text(
                text,
                textAlign: centered ? TextAlign.center : TextAlign.start,
                style: AppText.body12.copyWith(
                  color: isError ? AppColors.textError : AppColors.textSoft,
                  letterSpacing: 0.12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditButton extends StatelessWidget {
  const _EditButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: AppColors.surfaceRaised.withValues(alpha: 0.3)),
    );
    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null,
      label: 'Edit',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: ShapeDecoration(shape: shape, shadows: AppShadows.subtle),
          child: Material(
            color: AppColors.surfaceChip,
            shape: shape,
            child: InkWell(
              onTap: onPressed,
              customBorder: shape,
              child: SizedBox(
                height: 48,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 17),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        'assets/icons/arrow_left_12.svg',
                        width: 12,
                        height: 12,
                        colorFilter: const ColorFilter.mode(
                          AppColors.textPrimary,
                          BlendMode.srcIn,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Edit',
                        style: AppText.body14Medium.copyWith(
                          height: 20 / 14,
                          letterSpacing: -0.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LaunchButton extends StatelessWidget {
  const _LaunchButton({
    required this.label,
    required this.onPressed,
    required this.isBusy,
  });

  final String label;
  final VoidCallback? onPressed;

  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(12);
    return Semantics(
      container: true,
      button: true,
      enabled: !isBusy,
      label: label,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: AppShadows.launchButtonGlow,
          ),
          child: Material(
            color: AppColors.actionPrimary,
            borderRadius: borderRadius,
            child: InkWell(
              onTap: onPressed,
              borderRadius: borderRadius,
              child: SizedBox(
                height: 48,
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.title16.copyWith(
                              color: AppColors.textOnPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isBusy)
                        const SizedBox(
                          width: 13.3333,
                          height: 13.3333,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textOnPrimary,
                          ),
                        )
                      else
                        SvgPicture.asset(
                          'assets/icons/arrow_right_12.svg',
                          width: 13.3333,
                          height: 13.3333,
                          colorFilter: const ColorFilter.mode(
                            AppColors.textOnPrimary,
                            BlendMode.srcIn,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
