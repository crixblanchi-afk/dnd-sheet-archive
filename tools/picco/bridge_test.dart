import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:dnd_sheet_archive/data/sembast_character_repository.dart';
import 'package:dnd_sheet_archive/picco/picco_archive.dart';
import 'package:dnd_sheet_archive/picco/picco_server_io.dart';

void main() {
  test('C++ activity and Flutter HTTP bridge', () async {
    final db = await databaseFactoryMemory.openDatabase('mock');
    final repo = SembastCharacterRepository(db);
    final c = await repo.createCharacter('Aél – test');
    c.fields.addAll({
      'HPMax': '36',
      'HPCurrent': '28',
      for (int i = 19; i <= 27; i++) 'SlotsTotal $i': '4',
    });
    await repo.saveCharacter(c);
    final server = PiccoServer();
    final key = 'a' * 32;
    await server.start(PiccoArchive(repo, c.id), '127.0.0.1', key, port: 0);
    final proc = await Process.start(
      Platform.environment['PICCO_TEST_READER']!,
      [],
    );
    final client = HttpClient();
    addTearDown(() async {
      proc.kill();
      client.close(force: true);
      await server.close();
      await db.close();
    });
    final errors = utf8.decoder.bind(proc.stderr).join();
    final requests = <String>[];
    final statuses = <int>[];
    await for (final line
        in proc.stdout
            .transform(utf8.decoder)
            .transform(const LineSplitter())) {
      requests.add(line);
      final req = await client.open(
        line == 'GET' ? 'GET' : 'POST',
        '127.0.0.1',
        server.port!,
        '/v1/sheet',
      );
      req.headers.set('Authorization', 'Bearer $key');
      if (line != 'GET') {
        final data = utf8.encode(line);
        req.contentLength = data.length;
        req.add(data);
      }
      final res = await req.close();
      final data = await utf8.decoder.bind(res).join();
      statuses.add(res.statusCode);
      if (requests.length == 2) {
        final saved = (await repo.getCharacter(c.id))!;
        expect(saved.fields['HPCurrent'], '27');
        saved.fields['HPTemp'] = '7';
        await repo.saveCharacter(saved);
        proc.stdin.writeln('500 lost');
      } else {
        proc.stdin.writeln('${res.statusCode} $data');
      }
    }
    expect(await proc.exitCode, 0, reason: await errors);
    expect(requests[1], requests[2]);
    expect(statuses, [200, 200, 200, 409, 200]);
    expect((await repo.getCharacter(c.id))!.fields['HPTemp'], '7');
  });
}
