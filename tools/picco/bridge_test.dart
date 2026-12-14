import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:dnd_sheet_archive/data/sembast_character_repository.dart';
import 'package:dnd_sheet_archive/picco/picco_archive.dart';
import 'package:dnd_sheet_archive/picco/picco_ble.dart';

void main() {
  test('C++ activity and Flutter BLE bridge', () async {
    final db = await databaseFactoryMemory.openDatabase('mock');
    final repo = SembastCharacterRepository(db);
    final c = await repo.createCharacter('Aél – test');
    c.fields.addAll({
      'HPMax': '36',
      'Wpn1 Damage': 'original',
      'AttacksSpellcasting': 'nota',
      'HPCurrent': '28',
      for (int i = 19; i <= 27; i++) 'SlotsTotal $i': '4',
    });
    await repo.saveCharacter(c);
    final server = PiccoBle();
    final proc = await Process.start(
      Platform.environment['PICCO_TEST_READER']!,
      [],
    );
    addTearDown(() async {
      proc.kill();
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
      final res = await server.respond(
        PiccoArchive(repo, c.id, allowFull: requests.length >= 6),
        utf8.encode(line),
      );
      final data = utf8.decode(res.$2);
      statuses.add(res.$1);
      if (requests.length == 9) {
        final saved = (await repo.getCharacter(c.id))!;
        saved.fields['HPMax'] = '31';
        await repo.saveCharacter(saved);
      }
      if (requests.length == 7) {
        proc.stdin.writeln('500 lost');
        continue;
      }
      if (requests.length == 2) {
        final saved = (await repo.getCharacter(c.id))!;
        expect(saved.fields['HPCurrent'], '27');
        saved.fields['HPTemp'] = '7';
        await repo.saveCharacter(saved);
        proc.stdin.writeln('500 lost');
      } else {
        proc.stdin.writeln('${res.$1} $data');
      }
    }
    expect(await proc.exitCode, 0, reason: await errors);
    expect(requests[1], requests[2]);
    expect(statuses, [
      200,
      200,
      200,
      409,
      200,
      200,
      200,
      200,
      200,
      422,
      200,
      200,
      304,
    ]);
    expect(requests[6], requests[7]);
    final fields = (await repo.getCharacter(c.id))!.fields;
    expect(fields['PiccoRange1'], 'special');
    expect(fields['PiccoAmmo1'], '0');
    expect(fields['Wpn1 Damage'], 'original');
    expect(fields['AttacksSpellcasting'], 'nota');
    expect(
      (await repo.getCharacter(c.id))!.fields['Backstory'],
      'Dopo la città',
    );
    expect(
      (await repo.getCharacter(c.id))!.fields['Check Box 23'],
      'expertise',
    );
    expect((await repo.getCharacter(c.id))!.fields['HPTemp'], '7');
  });
}
