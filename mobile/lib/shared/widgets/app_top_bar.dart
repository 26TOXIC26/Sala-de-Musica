import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_text.dart';
import 'app_avatar.dart';
import 'app_button.dart';

/// The top of a page: a back button on the left, the small text `MUSIC ROOM`
/// with the title of the page under it in the middle, and room for one more
/// button on the right.
///
/// Figma: the component "Top bar" (390 x 64).
///
/// ```dart
/// AppTopBar(
///   title: 'Create account',
///   onBack: () => context.pop(),
///   trailing: TopBarProfileButton(onPressed: () => context.go('/profile')),
/// )
/// ```
///
/// The bar is 64 pixels high and as wide as the space it has. The left and the
/// right place are always 44 pixels wide (even when empty), so the title stays
/// in the middle of the screen. A title that is too long ends with `…`.
///
/// The bar does not go under the notch of a phone: put it inside a `SafeArea`
/// (a `Scaffold` body is not enough).
///
/// On a wide window a page keeps its content in a column in the middle. Give that
/// width as [contentMaxWidth]: the back button and the right button then stand at
/// the edges of that column (the same side room as the page,
/// `AppLayout.sideInset`), not at the far edges of the window. On a phone it
/// changes nothing.
class AppTopBar extends StatelessWidget {
  const AppTopBar({
    super.key,
    required this.title,
    this.onBack,
    this.trailing,
    this.backIconAsset = 'assets/icons/chevron_left.svg',
    this.backLabel = 'Back',
    this.titleStyle,
    this.contentMaxWidth,
  });

  /// The name of the page, for example `Create account`.
  final String title;

  /// What happens when the user taps the back button. `null` means: no back
  /// button (the place stays empty).
  final VoidCallback? onBack;

  /// The arrow of the back button, an SVG file of `assets/icons`. It points left
  /// (go back to the last page). A sheet that closes by going down uses
  /// `chevron_down.svg` (Figma: the variant "Change password" of the Top bar).
  final String backIconAsset;

  /// The name of the back button for a screen reader, and its tooltip.
  final String backLabel;

  /// A widget on the right, for example [TopBarProfileButton]. `null` means:
  /// nothing there.
  final Widget? trailing;

  /// How the title looks. `null` is `AppText.title22`. (The Now Playing frame is
  /// one of the first frames and has a smaller title, 18 with a line of 24.)
  final TextStyle? titleStyle;

  /// The width of the content column of the page, or `null`: the buttons at 20
  /// pixels from the edges of the bar, whatever its width.
  final double? contentMaxWidth;

  @override
  Widget build(BuildContext context) {
    final maxWidth = contentMaxWidth;
    if (maxWidth == null) return _bar(20);
    return LayoutBuilder(
      builder: (context, constraints) =>
          _bar(AppLayout.sideInset(constraints.maxWidth, maxWidth: maxWidth)),
    );
  }

  Widget _bar(double side) {
    return SizedBox(
      height: 64,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              height: 44,
              child: onBack == null
                  ? null
                  : _BackButton(
                      onPressed: onBack!,
                      iconAsset: backIconAsset,
                      label: backLabel,
                    ),
            ),
            const SizedBox(width: 10),
            // The title takes all the space that the two buttons leave.
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Figma: Label/12/Medium — 16 tracking 0.6, soft color.
                  Text(
                    'SALA DE MUSICA',
                    maxLines: 1,
                    style: AppText.label.copyWith(color: AppColors.textSoft),
                  ),
                  // Figma: Title/22/SemiBold — 28 tracking -0.5, centered.
                  Text(
                    title,
                    maxLines: 1,
                    // Too long: it ends with "…", and it is never cut in half.
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: titleStyle ?? AppText.title22,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(width: 44, height: 44, child: Center(child: trailing)),
          ],
        ),
      ),
    );
  }
}

/// The round profile button for the right of the [AppTopBar].
///
/// Figma: "Profile button" inside the Top bar. The circle is 32 pixels wide, and
/// the part that reacts to a tap is the 44 x 44 pixels around it.
///
/// Without a picture it is the cyan circle with a person of the design. **With an [image]** (the
/// picture of the signed in user: a page gives it through `MyProfileButton`, so the picture that
/// the user chose, or the one of their Google account, shows in every top bar) the picture fills
/// the same circle, and a [premium] account (bonus VI.3) has the ring of the primary color inside it
/// ([AppAvatar]), like everywhere else. A picture that cannot be loaded shows the person on a dark
/// disc ([AppAvatar]).
class TopBarProfileButton extends StatelessWidget {
  const TopBarProfileButton({
    super.key,
    required this.onPressed,
    this.image,
    this.premium = false,
  });

  /// The width and the height of the circle.
  static const double size = 32;

  /// What happens on a tap.
  final VoidCallback onPressed;

  /// The picture of the user, for example `NetworkImage(url)`. `null`: the cyan circle with a person.
  final ImageProvider? image;

  /// `true` for an account on the Premium offer: the ring of the primary color around the picture.
  final bool premium;

  @override
  Widget build(BuildContext context) {
    return _TopBarIconButton(
      tooltip: 'Profile',
      onPressed: onPressed,
      builder: (states) {
        final picture = image;
        if (picture != null) {
          return Center(
            child: SizedBox(
              width: size,
              height: size,
              child: Stack(
                children: [
                  AppAvatar(size: size, image: picture, premium: premium),
                  // The same veil as the cyan circle (pressed, focused, hovered), over the picture.
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: withStateVeil(
                          AppColors.surfaceTransparent,
                          AppColors.textOnPrimary,
                          states,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return Center(
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: withStateVeil(
                AppColors.accentCyan,
                AppColors.textOnPrimary,
                states,
              ),
            ),
            // Figma: the person, 16 pixels, in the dark text color.
            child: SvgPicture.asset(
              'assets/icons/user_round.svg',
              colorFilter: const ColorFilter.mode(
                AppColors.textOnPrimary,
                BlendMode.srcIn,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A text action for the right of the [AppTopBar], like *Save* (Figma: the Top
/// bar, variant *Edit profile*): the word in cyan, Inter Semi Bold 14, in a place
/// of 44 x 44 pixels.
///
/// `onPressed: null` makes it pale (40%).
class TopBarTextAction extends StatelessWidget {
  const TopBarTextAction({
    super.key,
    required this.label,
    required this.onPressed,
  });

  /// The word, for example `Save`. It must be short: the place is 44 wide.
  final String label;

  /// What happens on a tap. `null` means: the action is disabled.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          fixedSize: const Size(44, 44),
          minimumSize: const Size(44, 44),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: AppColors.accentCyan,
          disabledForegroundColor: AppColors.accentCyan.withValues(alpha: 0.4),
          // The same veil as the other buttons, as a light ring of the color.
          overlayColor: AppColors.accentCyan,
          // Figma: Body/14/Semi Bold with an "Auto" line (17 for a text of 14).
          textStyle: AppText.body14SemiBold.copyWith(height: 17 / 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(label, maxLines: 1),
      ),
    );
  }
}

/// The square back button (44 x 44, round corners of 12, dark grey).
class _BackButton extends StatelessWidget {
  const _BackButton({
    required this.onPressed,
    required this.iconAsset,
    required this.label,
  });

  final VoidCallback onPressed;
  final String iconAsset;
  final String label;

  @override
  Widget build(BuildContext context) {
    return _TopBarIconButton(
      tooltip: label,
      onPressed: onPressed,
      builder: (states) {
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: withStateVeil(
              AppColors.surfaceChip,
              AppColors.textSoft,
              states,
            ),
          ),
          child: Center(
            // Figma: "chevron-left" (or "chevron-down"), 18 pixels, in the soft
            // text color.
            child: SvgPicture.asset(
              iconAsset,
              colorFilter: const ColorFilter.mode(
                AppColors.textSoft,
                BlendMode.srcIn,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A button of 44 x 44 pixels with a look that we draw ourselves.
///
/// Flutter's `IconButton` gives what we do not want to write again: the tap,
/// the keyboard, the mouse, the name for a screen reader (the [tooltip]) and
/// the list of states. [builder] draws the look for these states (pressed,
/// hovered, focused), with the same veil as the other buttons.
class _TopBarIconButton extends StatefulWidget {
  const _TopBarIconButton({
    required this.tooltip,
    required this.onPressed,
    required this.builder,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final Widget Function(Set<WidgetState> states) builder;

  @override
  State<_TopBarIconButton> createState() => _TopBarIconButtonState();
}

class _TopBarIconButtonState extends State<_TopBarIconButton> {
  final _states = WidgetStatesController();

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: widget.tooltip,
      onPressed: widget.onPressed,
      statesController: _states,
      style: ButtonStyle(
        fixedSize: const WidgetStatePropertyAll(Size(44, 44)),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        // The look is drawn by the builder, so the button itself shows nothing.
        backgroundColor: WidgetStatePropertyAll(AppColors.surfaceTransparent),
        overlayColor: WidgetStatePropertyAll(AppColors.surfaceTransparent),
        splashFactory: NoSplash.splashFactory,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
      ),
      // The look is drawn again each time the state changes.
      icon: ValueListenableBuilder<Set<WidgetState>>(
        valueListenable: _states,
        builder: (context, states, child) {
          return SizedBox(width: 44, height: 44, child: widget.builder(states));
        },
      ),
    );
  }
}
