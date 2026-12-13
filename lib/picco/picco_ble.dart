import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'picco_archive.dart';

bool get piccoSupported =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

class PiccoBle {
  static const channel = MethodChannel('dnd_archive/picco_ble');
  bool paused = false;
  PiccoArchive? _archive;
  Future<void> start(
    PiccoArchive archive,
    String? address,
    Future<void> Function(String) paired,
    ValueChanged<String> status,
  ) async {
    _archive = archive;
    channel.setMethodCallHandler((call) async {
      if (_archive != archive) return null;
      switch (call.method) {
        case 'paired':
          await paired(call.arguments as String);
          return _archive == archive;
        case 'status':
          status(call.arguments as String);
          return null;
        case 'exchange':
          final result = await respond(
            archive,
            call.arguments as Uint8List,
            closed: () => _archive != archive,
          );
          return [result.$1, result.$2];
        default:
          throw MissingPluginException();
      }
    });
    await channel.invokeMethod<void>('start', address);
  }

  Future<void> close() async {
    if (_archive == null) return;
    _archive = null;
    channel.setMethodCallHandler(null);
    await channel.invokeMethod<void>('stop');
  }

  Future<(int, Uint8List)> respond(
    PiccoArchive archive,
    Uint8List bytes, {
    bool Function()? closed,
  }) async {
    (int, Uint8List) result(int code, [String body = '{}']) =>
        (code, utf8.encode(body));
    bool busy() => paused || (closed?.call() ?? false);
    if (busy()) return result(503);
    if (bytes.isEmpty || bytes.length > 24576) return result(400);
    try {
      final request = utf8.decode(bytes);
      if (request == 'GET2' ||
          RegExp(r'^GET2[a-f0-9]{64}$').hasMatch(request)) {
        final sheet = await archive.read(full: true);
        if (busy()) return result(503);
        final raw = utf8.encode(jsonEncode(sheet));
        final tag = sha256.convert(raw).toString();
        if (request.substring(4) == tag) return result(304);
        final tagged = utf8.encode(jsonEncode({...sheet, '_tag': tag}));
        if (tagged.length <= 98304) return (200, tagged);
        return raw.length <= 98304 ? (200, raw) : result(413);
      }
      final batch = jsonDecode(request);
      if (batch is! Map<String, dynamic>) return result(400);
      Json data;
      try {
        data = await archive.apply(batch, paused: busy);
      } on PiccoException catch (e) {
        // A rejected upload has no receipt. Release only this frozen attempt
        // so the reader can shorten its queued draft before trying again.
        if (e.code != 'large' || batch['layout'] != 2) rethrow;
        return result(
          422,
          jsonEncode({
            'range': true,
            'large': true,
            'sheet': {
              'id': archive.characterId,
              'name': '',
              'layout': 2,
              'locked': false,
              'resources': <String, Object?>{},
            },
          }),
        );
      }
      final response = utf8.encode(jsonEncode(data));
      if (response.length > 98304) return result(413);
      return (
        data['range'] == true
            ? 422
            : data.containsKey('conflicts')
            ? 409
            : 200,
        response,
      );
    } on PiccoException catch (e) {
      return result(switch (e.code) {
        'locked' => 423,
        'large' => 413,
        'range' => 422,
        'deleted' => 410,
        'busy' => 503,
        _ => 400,
      });
    } on FormatException {
      return result(400);
    } catch (_) {
      return result(500);
    }
  }
}
