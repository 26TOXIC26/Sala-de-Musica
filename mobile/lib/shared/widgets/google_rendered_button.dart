// The button that Google draws itself (the web only). `google_sign_in_web` can
// only be built for the web, so the real file is chosen when the app is built
// for the web (`dart.library.js_interop`); every other build (a phone, the tests)
// gets the small stand-in.
export 'google_rendered_button_stub.dart'
    if (dart.library.js_interop) 'google_rendered_button_web.dart';
