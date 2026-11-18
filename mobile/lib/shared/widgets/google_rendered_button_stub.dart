import 'package:flutter/widgets.dart';

/// Marks the button that Google draws, so a test can find it.
const renderedGoogleButtonKey = Key('rendered-google-button');

/// There is no such button outside the web. This empty box stands for it (the
/// tests look for [renderedGoogleButtonKey]).
Widget renderedGoogleButton(double width, {bool continueWith = false}) {
  return SizedBox(key: renderedGoogleButtonKey, width: width);
}
