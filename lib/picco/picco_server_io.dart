import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'picco_archive.dart';

const piccoSupported = true;

Future<List<String>> localAddresses() async => [
  for (final nic in await NetworkInterface.list(type: InternetAddressType.IPv4))
    for (final ip in nic.addresses)
      if (ip.address.startsWith('192.168.') ||
          ip.address.startsWith('10.') ||
          (ip.rawAddress[0] == 172 &&
              ip.rawAddress[1] >= 16 &&
              ip.rawAddress[1] <= 31))
        ip.address,
];

class PiccoServer {
  HttpServer? _server;
  bool paused = false;
  int? get port => _server?.port;
  Future<void> start(
    PiccoArchive archive,
    String address,
    String token, {
    int port = 47835,
  }) async {
    if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(token)) {
      throw ArgumentError('Token');
    }
    final server = await HttpServer.bind(InternetAddress(address), port);
    _server = server;
    server.idleTimeout = const Duration(seconds: 8);
    server.listen((request) => _handle(server, request, archive, token));
  }

  Future<void> _handle(
    HttpServer server,
    HttpRequest req,
    PiccoArchive archive,
    String token,
  ) async {
    final res = req.response;
    res.headers.contentType = ContentType.json;
    res.headers.set('Cache-Control', 'no-store');
    res.persistentConnection = false;
    try {
      if (req.headers.value('authorization') != 'Bearer $token' ||
          req.uri.path != '/v1/sheet') {
        res.statusCode = 403;
      } else if (paused || _server != server) {
        res.statusCode = 503;
      } else if (req.method == 'GET') {
        _send(res, await archive.read());
      } else if (req.method == 'POST' &&
          req.contentLength > 0 &&
          req.contentLength <= 4096) {
        final body = await utf8.decoder
            .bind(req)
            .join()
            .timeout(const Duration(seconds: 6));
        final batch = jsonDecode(body);
        if (batch is! Map<String, dynamic>) {
          throw const PiccoException('invalid');
        }
        final data = await archive.apply(
          batch,
          paused: () => paused || _server != server,
        );
        if (data.containsKey('conflicts')) res.statusCode = 409;
        _send(res, data);
      } else {
        res.statusCode = 400;
      }
    } on PiccoException catch (e) {
      res.statusCode = switch (e.code) {
        'locked' => 423,
        'deleted' => 410,
        'busy' => 503,
        _ => 400,
      };
      _send(res, {'error': e.code});
    } on FormatException {
      res.statusCode = 400;
    } catch (_) {
      res.statusCode = 500;
    } finally {
      try {
        await res.close();
      } catch (_) {
        /* La ricevuta rimane disponibile. */
      }
    }
  }

  void _send(HttpResponse response, Json data) {
    final bytes = utf8.encode(jsonEncode(data));
    response.contentLength = bytes.length;
    response.add(bytes);
  }

  Future<void> close() async {
    final old = _server;
    _server = null;
    await old?.close(force: true);
  }
}
