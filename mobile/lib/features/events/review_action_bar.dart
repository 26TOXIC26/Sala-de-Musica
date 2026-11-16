import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

/// The bar at the bottom of the review page: one short sentence, and two buttons, *Edit*
/// (back to the form) and *Launch Room & Open Queue* (see [ReviewActions]).
///
/// Figma: `1:473`, 390 wide: the page color at 95 percent over a blur of 12, a shadow
/// above it, 12 above and 16 under the content, 20 on the sides. The sentence is 6 from a
/// small green dot and is centered; 8 under it the row of buttons (48 high, 8 apart).
/// *Edit* is as wide as its content (a chip-colored button with a thin line, an arrow
/// and the word); *Launch* takes the rest, in cyan with a glow.
///
/// The page puts it at the bottom of a `Stack`, over the content that scrolls under it.
/// On a wide window give the width of the column of the page as [contentMaxWidth]: the
/// blur keeps the whole width, and the sentence and the buttons stand in the column.
/// On a phone held sideways (a window that is wide and low) ask for [oneRow]: the
/// sentence and the buttons share one row, so the bar is [oneRowHeight] high and not
/// 102 (it would hide most of a low window).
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

  /// The height of a bar of [oneRow] (without the home bar of the phone): 12 above the
  /// row of 48 and 16 under it. The page leaves this and some air at the end.
  static const double oneRowHeight = 76;

  /// The sentence above the buttons.
  final String note;

  /// Is the room on its way to the backend? Both buttons wait (a tap does nothing) and
  /// the arrow of *Launch* becomes a small spinner.
  final bool isBusy;

  /// Is the sentence a problem (the answer of the backend)? Then the dot and the words
  /// are in the error color.
  final bool noteIsError;

  /// *Edit*: back to the form.
  final VoidCallback onEdit;

  /// *Launch*. `null` means that it does nothing yet.
  final VoidCallback? onLaunch;

  /// The words of the big button.
  final String launchLabel;

  /// The width of the column of the page, or `null`: 20 pixels on the sides, whatever
  /// the width (a phone).
  final double? contentMaxWidth;

  /// `true`: the sentence, *Edit* and *Launch* in one row (see [ReviewActions.oneRow]).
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
      // The shadow is outside of the clip below, so the clip does not cut it.
      decoration: BoxDecoration(boxShadow: AppShadows.reviewBottomBar),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: ColoredBox(
            color: AppColors.backgroundPage.withValues(alpha: 0.95),
            child: maxWidth == null
                ? Padding(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      12,
                      20,
                      // 16 under the buttons, and the home bar of the phone.
                      16 + inset.bottom,
                    ),
                    child: actions,
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      // The side room of the page (and of a notch on a side).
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

/// The sentence of the review page and its two buttons, *Edit* and *Launch Room & Open
/// Queue*: what the [ReviewActionBar] shows over the bottom of a phone or a tablet. A big
/// tablet or a computer has no bar: the page puts these under the hero, with the
/// sentence on the left ([noteCentered] `false`).
///
/// The sentence is 6 from a small green dot; 8 under it the row of buttons (48 high, 8
/// apart). *Edit* is as wide as its content; *Launch* takes the rest.
///
/// With [oneRow] the sentence (on the left) and the two buttons stand in one row of 48,
/// for a window that is wide and low. *Launch* is then [oneRowLaunchWidth] wide and the
/// sentence takes the rest.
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

  /// The width of *Launch* in a row of [oneRow]: its words and arrow fit in it.
  static const double oneRowLaunchWidth = 280;

  /// The sentence above the buttons.
  final String note;

  /// Is the room on its way to the backend? Both buttons wait (see
  /// [ReviewActionBar.isBusy]).
  final bool isBusy;

  /// Is the sentence a problem? Then it is in the error color.
  final bool noteIsError;

  /// `true`: the sentence is in the middle (Figma). `false`: on the left.
  final bool noteCentered;

  /// `true`: one row, the sentence on the left of *Edit* and *Launch*; [noteCentered] is
  /// not used then (a sentence in the middle of a long row would be far from the
  /// buttons).
  final bool oneRow;

  /// *Edit*: back to the form.
  final VoidCallback onEdit;

  /// *Launch*. `null` means that it does nothing yet.
  final VoidCallback? onLaunch;

  /// The words of the big button.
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

/// The green dot and the sentence, in the middle or on the left (a problem is in the
/// error color).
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
                // Inter Regular 12, a line of 18, tracking 0.12, soft.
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

  /// `null` while the room is on its way: the button waits.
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
                        // Inter Medium 14, a line of 20, tracking -0.35.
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

  /// The room is on its way: a small spinner takes the place of the arrow.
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
                            // Plus Jakarta Sans SemiBold 16, a line of 24, tracking
                            // -0.45, in the page color.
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
                          // The arrow of the button of the form, a little bigger.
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
