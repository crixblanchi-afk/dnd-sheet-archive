import 'dart:convert';
import 'dart:io';
import 'package:dnd_sheet_archive/data/sembast_character_repository.dart';
import 'package:dnd_sheet_archive/models/character.dart';
import 'package:dnd_sheet_archive/models/game_system.dart';
import 'package:dnd_sheet_archive/picco/picco_archive.dart';
import 'package:dnd_sheet_archive/picco/picco_ble.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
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
  test('Bluetooth, sospensione e due invii simultanei', () async {
    final s = PiccoBle();
    Future<int> send({Json? body}) async {
      final res = await s.respond(
        bridge,
        utf8.encode(body == null ? 'GET2' : jsonEncode(body)),
      );
      return res.$1;
    }

    final first = await s.respond(bridge, utf8.encode('GET2'));
    final tag = jsonDecode(utf8.decode(first.$2))['_tag'];
    expect((await s.respond(bridge, utf8.encode('GET2$tag'))).$1, 304);
    expect((await s.respond(bridge, utf8.encode('broken'))).$1, 400);
    expect(await send(), 200);
    s.paused = true;
    expect(await send(), 503);
    s.paused = false;
    final batch = edit(c, {'HPCurrent': 17});
    expect(await Future.wait([send(body: batch), send(body: batch)]), [
      200,
      200,
    ]);
    expect((await repo.getCharacter(c.id))!.fields['HPCurrent'], '17');
  });
  test('scheda estesa solo dopo una nuova associazione', () async {
    expect((await bridge.read(full: true))['layout'], isNull);
    final full = PiccoArchive(repo, c.id, allowFull: true, readOnly: true);
    final data = await full.read(full: true);
    expect(data['locked'], true);
    expect((data['resources'] as Map).length, 338);
    expect((await full.read())['layout'], isNull);
    await expectLater(
      full.apply({'layout': 2}),
      throwsA(isA<PiccoException>()),
    );
  });
  test(
    'testo, nome e caselle: conflitto atomico, ricevuta e annullamento',
    () async {
      final full = PiccoArchive(repo, c.id, allowFull: true);
      final rows = (await full.read(full: true))['resources'] as Map;
      Json batch(String operation, Map<String, String> values) => {
        'id': c.id,
        'operation': operation,
        'layout': 2,
        'edits': {
          for (final e in values.entries)
            e.key: {'value': e.value, 'revision': rows[e.key]['revision']},
        },
      };
      final req = batch(op, {
        'CharacterName': 'Elèna',
        'Backstory': 'Una città',
        'Check Box 23': '2',
      });
      final ack = await full.apply(req);
      expect(await full.apply(req), ack);
      final saved = (await repo.getCharacter(c.id))!;
      expect(saved.name, 'Elèna');
      expect(saved.fields['CharacterName 2'], 'Elèna');
      expect(saved.fields['Check Box 23'], 'expertise');
      expect(
        (await full.apply(
          batch('a' * 32, {'Backstory': 'diversa', 'HPCurrent': '15'}),
        ))['conflicts'],
        ['Backstory'],
      );
      expect((await repo.getCharacter(c.id))!.fields['HPCurrent'], '28');
      saved.fields['GP'] = '42';
      await repo.saveCharacter(saved);
      await full.undo(op);
      final restored = (await repo.getCharacter(c.id))!;
      expect(restored.name, c.name);
      expect(restored.fields['GP'], '42');
      expect(restored.fields['Backstory'], isNull);
    },
  );
  test('rifiuta PF fuori intervallo e campi non previsti', () async {
    final full = PiccoArchive(repo, c.id, allowFull: true);
    final rows = (await full.read(full: true))['resources'] as Map;
    c.fields['HPMax'] = '30';
    await repo.saveCharacter(c);
    final reply = await full.apply({
      'layout': 2,
      'id': c.id,
      'operation': op,
      'edits': {
        'HPCurrent': {'value': '33', 'revision': rows['HPCurrent']['revision']},
      },
    });
    expect(reply['range'], true);
    expect(
      ((reply['sheet'] as Map)['resources'] as Map)['HPMax']['value'],
      '30',
    );
    for (final key in ['CharacterAppearanceImage', 'bogus']) {
      await expectLater(
        full.apply({
          'layout': 2,
          'id': c.id,
          'operation': op,
          'edits': {
            key: {'value': '88', 'revision': rows['HPCurrent']['revision']},
          },
        }),
        throwsA(isA<PiccoException>()),
      );
    }
    expect((await repo.getCharacter(c.id))!.fields['HPCurrent'], '28');
  });

  test('scheda completa con miniatura, commento e 338 campi', () async {
    final photo = img.Image(width: 2, height: 2)..clear(img.ColorRgb8(0, 0, 0));
    c.fields['CharacterAppearanceImage'] = await repo.storeImage(
      img.encodePng(photo),
    );
    c.comments['Spells 1015'] = 'Preparato ieri';
    await repo.saveCharacter(c);
    final full = PiccoArchive(repo, c.id, allowFull: true);
    final data = await full.read(full: true);
    expect((data['images'] as Map)['CharacterAppearanceImage'], 'f' * 2304);
    final rows = data['resources'] as Map;
    expect(rows.length, 339);
    const key = 'note:Spells 1015';
    await full.apply({
      'layout': 2,
      'id': c.id,
      'operation': op,
      'edits': {
        key: {'value': 'Nota nuova', 'revision': rows[key]['revision']},
      },
    });
    expect(
      (await repo.getCharacter(c.id))!.comments['Spells 1015'],
      'Nota nuova',
    );
    await full.undo(op);
    expect(
      (await repo.getCharacter(c.id))!.comments['Spells 1015'],
      'Preparato ieri',
    );
  });
  test(
    'risposta e conflitto troppo grandi mantengono il valore sul telefono',
    () async {
      final full = PiccoArchive(repo, c.id, allowFull: true);
      final rows = (await full.read(full: true))['resources'] as Map;
      c.fields['Backstory'] = 'è' * 50000;
      await repo.saveCharacter(c);
      final large = throwsA(
        isA<PiccoException>().having((e) => e.code, 'code', 'large'),
      );
      await expectLater(full.read(full: true), large);
      await expectLater(
        full.apply({
          'layout': 2,
          'id': c.id,
          'operation': op,
          'edits': {
            'Backstory': {
              'value': 'Nuova',
              'revision': rows['Backstory']['revision'],
            },
          },
        }),
        large,
      );
      expect(
        (await repo.getCharacter(c.id))!.fields['Backstory'],
        c.fields['Backstory'],
      );
    },
  );
  test(
    'BLE rifiuta una modifica che supera 96 KiB prima di salvarla',
    () async {
      final full = PiccoArchive(repo, c.id, allowFull: true);
      final empty = await full.read(full: true);
      c.fields['Backstory'] =
          'x' * (98000 - utf8.encode(jsonEncode(empty)).length);
      await repo.saveCharacter(c);
      final resources = (await full.read(full: true))['resources'] as Map;
      final batch = {
        'layout': 2,
        'id': c.id,
        'operation': op,
        'edits': {
          'Allies': {
            'value': 'a' * 1024,
            'revision': resources['Allies']['revision'],
          },
        },
      };
      final result = await PiccoBle().respond(
        full,
        utf8.encode(jsonEncode(batch)),
      );
      expect(result.$1, 422);
      expect(jsonDecode(utf8.decode(result.$2))['large'], true);
      expect(
        (await repo.getCharacter(c.id))!.fields['Allies'],
        c.fields['Allies'],
      );
      await full.read(full: true);
    },
  );
}
