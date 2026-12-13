import 'dart:convert';
import 'dart:io';
import 'package:dnd_sheet_archive/data/sembast_character_repository.dart';
import 'package:dnd_sheet_archive/models/character.dart';
import 'package:dnd_sheet_archive/models/game_system.dart';
import 'package:dnd_sheet_archive/picco/picco_archive.dart';
import 'package:dnd_sheet_archive/picco/picco_server_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_io.dart';

void main() {
  late Directory dir;
  late SembastCharacterRepository repo;
  late Character c;
  late PiccoArchive bridge;
  const op = '12345678123456781234567812345678';
  Future<void> start() async {
    repo = SembastCharacterRepository(
      await databaseFactoryIo.openDatabase('${dir.path}/data.db'),
    );
  }

  Json edit(Character source, Map<String, int> changes) {
    final rows = piccoSheet(source)['resources'] as Map;
    return {
      'id': source.id,
      'operation': op,
      'edits': {
        for (final e in changes.entries)
          e.key: {'revision': rows[e.key]['revision'], 'value': e.value},
      },
    };
  }

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('picco-test');
    await start();
    c = await repo.createCharacter('Aeldrin');
    c.fields.addAll({
      'HPMax': '36',
      'HPCurrent': '28',
      'SlotsTotal 19': '4',
      'SlotsRemaining 19': '1',
    });
    await repo.saveCharacter(c);
    bridge = PiccoArchive(repo, c.id);
  });
  tearDown(() async {
    await repo.database.close();
    await dir.delete(recursive: true);
  });
  test(
    'sola lettura imposta il blocco anche sul server senza bloccare la scheda locale',
    () async {
      final readonly = PiccoArchive(repo, c.id, readOnly: true);
      expect((await readonly.read())['locked'], true);
      await expectLater(
        readonly.apply(edit(c, {'HPCurrent': 17})),
        throwsA(isA<PiccoException>()),
      );
      expect((await repo.getCharacter(c.id))!.locked, false);
      expect((await repo.getCharacter(c.id))!.fields['HPCurrent'], '28');
    },
  );
  test('annullamento selettivo e invio duplicato dopo il ripristino', () async {
    final batch = edit(c, {'HPCurrent': 17});
    await bridge.apply(batch);
    final last = (await bridge.lastChange())!;
    final saved = (await repo.getCharacter(c.id))!;
    saved.fields['AC'] = '15';
    await repo.saveCharacter(saved);
    await bridge.undo(last.operation);
    await bridge.apply(batch);
    expect(
      (await repo.getCharacter(c.id))!.fields,
      containsPair('HPCurrent', '28'),
    );
    expect((await repo.getCharacter(c.id))!.fields, containsPair('AC', '15'));
    expect(await bridge.lastChange(), isNull);
  });
  test(
    'annullamento rifiutato dopo una nuova modifica agli stessi PF',
    () async {
      await bridge.apply(edit(c, {'HPCurrent': 17}));
      final saved = (await repo.getCharacter(c.id))!;
      saved.fields['HPCurrent'] = '16';
      await repo.saveCharacter(saved);
      await expectLater(bridge.undo(op), throwsA(isA<PiccoException>()));
      expect((await repo.getCharacter(c.id))!.fields['HPCurrent'], '16');
    },
  );
  test('perdita della conferma e riavvio non ripetono la scrittura', () async {
    final batch = edit(c, {'HPCurrent': 26, 'SlotsRemaining 19': 2});
    final response = await bridge.apply(batch);
    expect(response['ack'], op);
    await repo.database.close();
    await start();
    final saved = (await repo.getCharacter(c.id))!;
    expect(saved.fields['HPCurrent'], '26');
    expect(saved.fields['SlotsRemaining 19'], '2');
    saved.fields['HPCurrent'] = '18';
    await repo.saveCharacter(saved);
    bridge = PiccoArchive(repo, c.id);
    expect(await bridge.apply(batch), response);
    expect((await repo.getCharacter(c.id))!.fields['HPCurrent'], '18');
    await expectLater(
      bridge.apply(edit(saved, {'HPCurrent': 24})),
      throwsA(isA<PiccoException>()),
    );
  });
  test(
    'conflitto sullo stesso campo blocca tutto il lotto anche se torna al valore iniziale',
    () async {
      final batch = edit(c, {'HPCurrent': 23, 'HPTemp': 10});
      for (final hp in ['20', '28']) {
        c.fields['HPCurrent'] = hp;
        await repo.saveCharacter(c);
      }
      expect((await bridge.apply(batch))['conflicts'], ['HPCurrent']);
      expect(
        (await repo.getCharacter(c.id))!.fields.containsKey('HPTemp'),
        false,
      );
    },
  );
  test('campi diversi, limiti, blocco ed eliminazione', () async {
    final batch = edit(c, {'HPCurrent': 23});
    c.fields['AC'] = '18';
    await repo.saveCharacter(c);
    await expectLater(
      bridge.apply(edit(c, {'HPCurrent': 37})),
      throwsA(isA<PiccoException>()),
    );
    await bridge.apply(batch);
    expect((await repo.getCharacter(c.id))!.fields['AC'], '18');
    c.locked = true;
    await repo.saveCharacter(c);
    final blocked = edit(c, {'HPCurrent': 10})..['operation'] = '0' * 32;
    await expectLater(bridge.apply(blocked), throwsA(isA<PiccoException>()));
    await repo.deleteCharacter(c.id);
    await expectLater(bridge.apply(blocked), throwsA(isA<PiccoException>()));
    expect(await repo.getCharacter(c.id), isNull);
  });
  test('Daggerheart mantiene le caselle non consecutive', () async {
    final dh = await repo.createCharacter(
      'Neris',
      system: GameSystem.daggerheart,
    );
    dh.fields['DH_Stress_3'] = true;
    await repo.saveCharacter(dh);
    await PiccoArchive(repo, dh.id).apply(edit(dh, {'Stress': 2, 'Hope': 3}));
    final saved = (await repo.getCharacter(dh.id))!.fields;
    expect(saved['DH_Stress_3'], true);
    expect(saved['DH_Stress_1'], true);
    expect(saved['DH_Hope_3'], true);
  });
  test(
    'HTTP su loopback, accesso, sospensione e due invii simultanei',
    () async {
      final s = PiccoServer();
      await s.start(bridge, '127.0.0.1', op, port: 0);
      final client = HttpClient();
      addTearDown(() async {
        client.close(force: true);
        await s.close();
      });
      Future<int> send({String? key, Json? body}) async {
        final req = await client.open(
          body == null ? 'GET' : 'POST',
          '127.0.0.1',
          s.port!,
          '/v1/sheet',
        );
        if (key != null) req.headers.set('Authorization', 'Bearer $key');
        if (body != null) {
          final bytes = utf8.encode(jsonEncode(body));
          req.contentLength = bytes.length;
          req.add(bytes);
        }
        final res = await req.close();
        final data = await utf8.decoder.bind(res).join();
        if (res.statusCode == 200) {
          expect(
            jsonDecode(data)[body == null ? 'id' : 'ack'],
            body == null ? c.id : op,
          );
        }
        return res.statusCode;
      }

      expect(await send(), 403);
      expect(await send(key: op), 200);
      s.paused = true;
      expect(await send(key: op), 503);
      s.paused = false;
      final batch = edit(c, {'HPCurrent': 17});
      expect(
        await Future.wait([
          send(key: op, body: batch),
          send(key: op, body: batch),
        ]),
        [200, 200],
      );
      expect((await repo.getCharacter(c.id))!.fields['HPCurrent'], '17');
    },
  );
}
