import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_layout.dart';
import 'google_rendered_button.dart';

@immutable
class GoogleWebSignIn {
  const GoogleWebSignIn({
    required this.ready,
    required this.tokens,
    required this.onToken,
  });

  final Future<void> ready;

  final Stream<String> tokens;

  final ValueChanged<String> onToken;
}

class GoogleWebButton extends StatefulWidget {
  const GoogleWebButton({
    super.key,
    required this.web,
    required this.fallback,
    this.continueWith = false,
  });

  final GoogleWebSignIn web;

  final bool continueWith;

  final Widget fallback;

  @override
  State<GoogleWebButton> createState() => _GoogleWebButtonState();
}

class _GoogleWebButtonState extends State<GoogleWebButton> {
  StreamSubscription<String>? _subscription;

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
      (token) => widget.web.onToken(token),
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
