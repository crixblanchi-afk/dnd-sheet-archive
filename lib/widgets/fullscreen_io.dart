import 'dart:io';

import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

Future<void> setFullscreen(bool enabled) async {
  if (Platform.isAndroid || Platform.isIOS) {
    await SystemChrome.setEnabledSystemUIMode(
      enabled ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
  } else {
    await windowManager.ensureInitialized();
    await windowManager.setFullScreen(enabled);
  }
}

VoidCallback watchFullscreen(ValueChanged<bool> changed) => () {};
