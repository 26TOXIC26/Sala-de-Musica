import 'package:flutter/widgets.dart';
import 'package:google_sign_in_web/web_only.dart' as google;

const renderedGoogleButtonKey = Key('rendered-google-button');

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
