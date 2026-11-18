import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_layout.dart';
import 'google_rendered_button.dart';

/// What the Google button of the web needs from the page.
@immutable
class GoogleWebSignIn {
  const GoogleWebSignIn({
    required this.ready,
    required this.tokens,
    required this.onToken,
  });

  /// Completes when Google is ready (see `GoogleSignInService.ready`).
  final Future<void> ready;

  /// The ID tokens that the button of Google gives. It must be the same stream
  /// every time (see `GoogleSignInService.tokens`).
  final Stream<String> tokens;

  /// What the page does with a token (it signs the user in).
  final ValueChanged<String> onToken;
}

/// The Google button of the web.
///
/// On the web only the button that Google draws can start a sign-in. This widget
/// shows it, 48 pixels high like our other buttons, and gives every ID token that
/// it produces to [GoogleWebSignIn.onToken].
///
/// Until Google is ready (or if it cannot start) it shows [fallback], our own
/// button, so the slot is never empty and a tap still says something.
class GoogleWebButton extends StatefulWidget {
  const GoogleWebButton({
    super.key,
    required this.web,
    required this.fallback,
    this.continueWith = false,
  });

  final GoogleWebSignIn web;

  /// The button says *Continue with Google* instead of *Sign in with Google* (the link of Settings).
  final bool continueWith;

  /// Shown while Google is not ready (or when it failed).
  final Widget fallback;

  @override
  State<GoogleWebButton> createState() => _GoogleWebButtonState();
}

class _GoogleWebButtonState extends State<GoogleWebButton> {
  StreamSubscription<String>? _subscription;

  // Google's button is a part of the web page, and drawing it is slow. So it is
  // made once for a width, not at every rebuild of the page (the Register page
  // rebuilds at every key that the user types).
  Widget? _button;
  double? _buttonWidth;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(GoogleWebButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.web.tokens != widget.web.tokens) {
      _subscription?.cancel();
      _listen();
    }
  }

  void _listen() {
    _subscription = widget.web.tokens.listen(
      // `widget.web` is read at the time of the token: it is always the latest
      // one, even if the page was rebuilt since.
      (token) => widget.web.onToken(token),
      // A problem of Google is not for the user: the button is still there.
      onError: (Object _) {},
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: widget.web.ready,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done ||
            snapshot.hasError) {
          return widget.fallback;
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            // Google draws its button at most 400 wide. A wider slot (a wide
            // window) keeps the button at 400, in the middle: the other buttons
            // of the page have that width too, and the button is not drawn again
            // at every pixel while the window is being resized.
            final width = math.min(
              constraints.maxWidth,
              AppLayout.accountMaxWidth,
            );
            if (_button == null || _buttonWidth != width) {
              _button = renderedGoogleButton(
                width,
                continueWith: widget.continueWith,
              );
              _buttonWidth = width;
            }
            return Center(
              heightFactor: 1,
              child: SizedBox(width: width, height: 48, child: _button),
            );
          },
        );
      },
    );
  }
}
