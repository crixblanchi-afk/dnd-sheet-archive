import 'picco_archive.dart';

const piccoSupported = false;
Future<List<String>> localAddresses() async => [];

class PiccoServer {
  bool paused = false;
  Future<void> start(
    PiccoArchive archive,
    String address,
    String token,
  ) async => throw UnsupportedError('Web');
  Future<void> close() async {}
}
