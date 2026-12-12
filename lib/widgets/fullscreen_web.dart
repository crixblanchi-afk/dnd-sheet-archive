import 'dart:js_interop';
import 'package:web/web.dart';

Future<void> setFullscreen(bool enabled) async {
  if (enabled) {
    await document.documentElement!.requestFullscreen().toDart;
  } else if (document.fullscreenElement != null) {
    await document.exitFullscreen().toDart;
  }
}

void Function() watchFullscreen(void Function(bool) changed) {
  final listener = ((Event _) => changed(
    document.fullscreenElement != null,
  )).toJS;
  document.addEventListener('fullscreenchange', listener);
  return () => document.removeEventListener('fullscreenchange', listener);
}
