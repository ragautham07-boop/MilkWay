import 'dart:js_interop';

@JS('window.open')
external JSAny? _windowOpen(JSString url, JSString target);

Future<bool> openExternalUrl(String url) async {
  _windowOpen(url.toJS, '_blank'.toJS);
  return true;
}