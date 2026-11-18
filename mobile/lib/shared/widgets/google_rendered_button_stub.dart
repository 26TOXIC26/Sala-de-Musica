import 'package:flutter/widgets.dart';

const renderedGoogleButtonKey = Key('rendered-google-button');

Widget renderedGoogleButton(double width, {bool continueWith = false}) {
  return SizedBox(key: renderedGoogleButtonKey, width: width);
}
