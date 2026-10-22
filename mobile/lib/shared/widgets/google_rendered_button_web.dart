import 'package:flutter/widgets.dart';
import 'package:google_sign_in_web/web_only.dart' as google;

/// Marks the button that Google draws, so a test can find it.
const renderedGoogleButtonKey = Key('rendered-google-button');

/// The sign-in button that Google draws, [width] pixels wide.
///
/// Only this button can start a Google sign-in on the web: a button of our own
/// cannot. We ask for the look that fits our dark pages: black, square corners,
/// the short text "Sign in", in English (without [locale] Google writes it in the
/// language of the browser).
Widget renderedGoogleButton(double width) {
  return KeyedSubtree(
    key: renderedGoogleButtonKey,
    child: google.renderButton(
      configuration: google.GSIButtonConfiguration(
        type: google.GSIButtonType.standard,
        theme: google.GSIButtonTheme.filledBlack,
        size: google.GSIButtonSize.large,
        text: google.GSIButtonText.signin,
        shape: google.GSIButtonShape.rectangular,
        minimumWidth: width,
        locale: 'en',
      ),
    ),
  );
}
