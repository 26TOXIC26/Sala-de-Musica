import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/logo_mark.dart';

/// The splash page: the logo and the name of the app, while the app checks the
/// saved login (see `loginCheckProvider`).
///
/// Figma: "Music Room — Splash" (`17:48873`).
///
/// The user does not stay here: the router opens another page as soon as it
/// knows if the user is signed in (see `routeGuard`). A user with no saved
/// login never sees it, because there is nothing to check.
///
/// Everything sits in the middle of the screen, like in Figma: a soft glow, the
/// logo tile, the name with its green dot, and the tagline. A thin loading bar
/// is near the bottom. Figma draws the bar still; here the bar moves, so the
/// user can see that the app is working.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  // One trip of the bar from the left to the right takes this long. It then
  // comes back, and so on.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  late final Animation<double> _position = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOut,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A person who turned the animations off in the phone sees the bar still,
    // at the place where Figma draws it (on the left).
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Figma: the glow is 32 pixels above the middle of the screen.
          Center(
            child: Transform.translate(
              offset: const Offset(0, -32),
              child: const _AmbientGlow(),
            ),
          ),
          const Center(child: _BrandIdentity()),
          // Figma: the bar is 52 pixels above the bottom edge.
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 52),
              child: _LoadingBar(position: _position),
            ),
          ),
        ],
      ),
    );
  }
}

/// A soft cyan light behind the logo. Figma: a circle of 240 pixels in
/// `surface/teal-tint` with a layer blur of 70.
class _AmbientGlow extends StatelessWidget {
  const _AmbientGlow();

  @override
  Widget build(BuildContext context) {
    // Figma's blur number is two times the width of the blur ("sigma"), so 70
    // in Figma is 35 here (see `AppShadows`). `decal` fades the light to
    // nothing at the edge, and does not repeat it.
    return ImageFiltered(
      imageFilter: ImageFilter.blur(
        sigmaX: 35,
        sigmaY: 35,
        tileMode: TileMode.decal,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surfaceTealTint,
        ),
        child: const SizedBox(width: 240, height: 240),
      ),
    );
  }
}

/// The logo tile, the name and the tagline, one under the other, 22 pixels
/// apart. Figma: "Brand identity".
class _BrandIdentity extends StatelessWidget {
  const _BrandIdentity();

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Figma: the block is 350 pixels wide on a 390 pixel screen.
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _LogoTile(),
          const SizedBox(height: 22),
          const _Wordmark(),
          const SizedBox(height: 22),
          Text(
            'Music sounds better together.',
            textAlign: TextAlign.center,
            // Figma: Body/14/Regular, in `text/soft`.
            style: AppText.body14.copyWith(color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}

/// The logo of Sala de Musica (the headphones and the S, `assets/images/logo_mark.png`) in a
/// round-cornered tile with a thin line. Figma: "Logo tile", 64 pixels, corners of 18.
///
/// The picture is the same logo as the icon of the app and the start screen of the phone, so
/// the three screens that the user sees one after the other show one brand. (Figma drew the
/// broadcast sign (•) here; it stays the sign of the Live parts of the app.)
class _LogoTile extends StatelessWidget {
  const _LogoTile();

  @override
  Widget build(BuildContext context) => const LogoMark(size: 64, radius: 18);
}

/// "Sala de Musica" and a small green dot ("online"). Figma: "Wordmark".
///
/// The name is longer than the old one, so the wordmark shrinks to the room that it has
/// (`FittedBox`) instead of coming out of the screen: a small phone, or a big text asked for
/// in the settings of the device, still shows the whole name.
class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Sala de Musica',
            // Figma: the Title/28 font, but with a tracking of -0.7 and the
            // natural line height of the font (35 pixels), not 36.
            style: AppText.title28.copyWith(
              letterSpacing: -0.7,
              height: 35 / 28,
            ),
          ),
          const SizedBox(width: 7),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.statusSuccess,
              shape: BoxShape.circle,
            ),
            child: const SizedBox(width: 7, height: 7),
          ),
        ],
      ),
    );
  }
}

/// The thin bar: a track of 120 pixels, and a cyan piece of 78 pixels that
/// travels from one end to the other. Figma: "Loading indicator" (it draws the
/// piece at the left end).
class _LoadingBar extends StatelessWidget {
  const _LoadingBar({required this.position});

  /// 0 = the piece is at the left end, 1 = at the right end.
  final Animation<double> position;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: SizedBox(
        width: 120,
        height: 2,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceRaised,
            borderRadius: BorderRadius.circular(999),
          ),
          child: AnimatedBuilder(
            animation: position,
            builder: (context, child) {
              // `Alignment` goes from -1 (left end) to 1 (right end).
              return Align(
                alignment: Alignment(2 * position.value - 1, 0),
                child: child,
              );
            },
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.actionPrimary,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const SizedBox(width: 78, height: 2),
            ),
          ),
        ),
      ),
    );
  }
}
