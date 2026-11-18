import 'package:flutter/widgets.dart';
import 'package:google_sign_in_web/web_only.dart' as google;

/// Marks the button that Google draws, so a test can find it.
const renderedGoogleButtonKey = Key('rendered-google-button');

/// The sign-in button that Google draws, [width] pixels wide. With [continueWith] it says *Continue
/// with Google* (the link of an account in Settings: the user is signed in already).
///
/// Only this button can start a Google sign-in on the web: a button of our own
/// cannot. We ask for the look that fits our dark pages: black, square corners,
/// the text "Sign in with Google", in English (without [locale] Google writes it
/// in the language of the browser). The button has the whole width of the row,
/// at most 400 pixels (the limit of Google).
Widget renderedGoogleButton(double width, {bool continueWith = false}) {
  return KeyedSubtree(
    key: renderedGoogleButtonKey,
    child: google.renderButton(
      configuration: google.GSIButtonConfiguration(
        type: google.GSIButtonType.standard,
        theme: google.GSIButtonTheme.filledBlack,
        size: google.GSIButtonSize.large,
        text: continueWith
            ? google.GSIButtonText.continueWith
            : google.GSIButtonText.signinWith,
        shape: google.GSIButtonShape.rectangular,
        minimumWidth: width,
        locale: 'en',
      ),
    ),
  );
}
