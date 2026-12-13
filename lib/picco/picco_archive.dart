import 'dart:convert';

import 'package:image/image.dart' as img;
import 'package:crypto/crypto.dart';
import 'package:sembast/sembast.dart';

import '../data/sembast_character_repository.dart';
import '../models/character.dart';
import '../models/character_merge.dart';
import '../models/game_system.dart';

import 'picco_fields.dart';
import '../models/vertical_sheet_schema.dart';
part 'picco_full.dart';

typedef Json = Map<String, Object?>;

class PiccoException implements Exception {
  const PiccoException(this.code);
  final String code;
}

String _hash(Object data) =>
    sha256.convert(utf8.encode(jsonEncode(data))).toString();

class _Resource {
  _Resource(this.label, this.value, this.max, this.fields, this.write);
  final String label;
  final int value;
  final int? max;
  final List<String> fields;
  final void Function(int) write;

  Json describe(Character c) => {
    'label': label,
    'value': value,
    'max': max,
    'revision': _hash([
      c.id,
      c.system.id,
      c.daggerheartClass?.id,
      max,
      for (final key in fields)
        [
          key,
          c.fields[key],
          (c.clocks['field:$key'] ?? c.clockFloor).toUtc().toIso8601String(),
        ],
    ]),
  };
}

// Una risorsa può corrispondere a più caselle. Si controllano anche i
// limiti della scheda e si preservano le caselle segnate non consecutive.
Map<String, _Resource> _resources(Character c) {
  final result = <String, _Resource>{};
  int? number(String key, {int? empty}) {
    final raw = c.fields[key]?.toString().trim() ?? '';
    return raw.isEmpty ? empty : int.tryParse(raw);
  }

  if (c.system == GameSystem.dnd5e) {
    void numeric(
      String key,
      String label, {
      String? limit,
      bool spent = false,
    }) {
      final max = limit == null ? null : number(limit);
      final raw = number(key, empty: key == 'HPCurrent' ? null : 0);
      if (raw == null ||
          raw < 0 ||
          raw > 0x7fffffff ||
          (max != null && max > 0x7fffffff) ||
          limit != null && (max == null || max <= 0 || raw > max)) {
        return;
      }
      result[key] = _Resource(
        label,
        spent ? max! - raw : raw,
        max,
        [key, ?limit],
        (n) => c.fields[key] = (spent ? max! - n : n).toString(),
      );
    }

    numeric('HPCurrent', 'Punti ferita', limit: 'HPMax');
    numeric('HPTemp', 'PF temporanei');
    for (var level = 1; level <= 9; level++) {
      final suffix = 18 + level;
      numeric(
        'SlotsRemaining $suffix',
        'Slot di $level°',
        limit: 'SlotsTotal $suffix',
        spent: true,
      );
    }
  } else {
    void boxes(
      String key,
      String label,
      int initial, {
      bool configurable = false,
    }) {
      final prefix = 'DH_${key}_';
      final limit = '${prefix}Max';
      final count = configurable ? 12 : initial;
      var max = configurable ? number(limit, empty: initial) : initial;
      if (max == null || max < 1 || max > count) return;
      final keys = [for (int i = 1; i <= count; i++) '$prefix$i'];
      bool checked(String k) =>
          c.fields[k] == true || c.fields[k] == 'expertise';
      for (var i = 0; i < keys.length; i++) {
        if (checked(keys[i]) && i >= max!) max = i + 1;
      }
      final active = keys.take(max!).toList();
      final value = active.where(checked).length;
      result[key] = _Resource(
        label,
        value,
        max,
        [...keys, if (configurable) limit],
        (n) {
          if (n < value) {
            for (final k in active.reversed.where(checked).take(value - n)) {
              c.fields.remove(k);
            }
          } else {
            for (final k in active.where((k) => !checked(k)).take(n - value)) {
              c.fields[k] = true;
            }
          }
        },
      );
    }

    boxes(
      'HP',
      'PF segnati',
      c.daggerheartClass!.startingHp,
      configurable: true,
    );
    boxes(
      'Stress',
      'Stress',
      c.daggerheartClass!.startingStress,
      configurable: true,
    );
    boxes('Hope', 'Hope', 6);
    boxes('ArmorSlot', 'Armatura usata', 12);
  }
  return result;
}

Json piccoSheet(Character c) => {
  'id': c.id,
  'name': c.name,
  'system': c.system.label,
  'locked': c.locked,
  'resources': {
    for (final e in _resources(c).entries) e.key: e.value.describe(c),
  },
};

class PiccoArchive {
  PiccoArchive(
    this.repository,
    this.characterId, {
    this.readOnly = false,
    this.allowFull = false,
  });
  final bool readOnly, allowFull;
  final _pictures = <String, (String, String)>{};
  final SembastCharacterRepository repository;
  final String characterId;
  static final _characters = stringMapStoreFactory.store('characters');
  static final _journal = stringMapStoreFactory.store('picco_receipts_v1');

  static final _last = stringMapStoreFactory.store('picco_last_v1');

  /// Ripristina soltanto i campi toccati dall'ultimo invio. La conferma
  /// dell'utente si riferisce a quell'invio, anche se nel frattempo ne arriva un altro.
  Future<({String operation, String summary})?> lastChange() async {
    final last = await _last.record(characterId).get(repository.database);
    if (last == null) return null;
    return (
      operation: last['operation']! as String,
      summary: last['summary']! as String,
    );
  }

  Future<void> undo(String operation) async {
    await repository.database.transaction((tx) async {
      final lastRef = _last.record(characterId);
      final last = await lastRef.get(tx);
      if (last == null || last['operation'] != operation) {
        throw const PiccoException('changed');
      }
      final record = _characters.record(characterId);
      final data = await record.get(tx);
      if (data == null) throw const PiccoException('deleted');
      final current = Character.fromJson(data);
      if (current.locked) throw const PiccoException('locked');
      if (last['layout'] == 2) {
        final restored = _undoFull(current, last);
        stampCharacterChanges(
          before: current,
          after: restored,
          now: DateTime.now(),
        );
        await record.put(tx, restored.toJson());
        await lastRef.delete(tx);
        return;
      }
      final rows = _resources(current);
      final revisions = last['revisions']! as Map;
      final fields = last['fields']! as Map;
      final next = current.copy();
      for (final entry in revisions.entries) {
        final row = rows[entry.key];
        if (row == null || row.describe(current)['revision'] != entry.value) {
          throw const PiccoException('changed');
        }
        for (final key in row.fields) {
          if (fields.containsKey(key)) {
            next.fields[key] = fields[key];
          } else {
            next.fields.remove(key);
          }
        }
      }
      stampCharacterChanges(before: current, after: next, now: DateTime.now());
      await record.put(tx, next.toJson());
      await lastRef.delete(tx);
    });
    await repository.syncTracker.markChanged();
  }

  Future<Json> read({bool full = false}) async {
    final c = await repository.getCharacter(characterId);
    if (c == null) throw const PiccoException('deleted');
    if (full && allowFull && c.system == GameSystem.dnd5e) return _readFull(c);
    return {...piccoSheet(c), if (readOnly) 'locked': true};
  }

  // La ricevuta segue la scheda nel log. Se manca dopo una chiusura
  // improvvisa, la revisione precedente è ormai obsoleta: niente doppio delta.
  Future<Json> apply(Json batch, {bool Function()? paused}) async {
    if (readOnly) throw const PiccoException('locked');
    final full = batch['layout'] == 2;
    if (full && !allowFull) throw const PiccoException('locked');
    final id = batch['operation'];
    final edits = batch['edits'];
    if (batch['id'] != characterId ||
        id is! String ||
        !RegExp(r'^[a-f0-9]{32}$').hasMatch(id) ||
        edits is! Map<String, dynamic> ||
        edits.isEmpty ||
        edits.length > (full ? 128 : 11)) {
      throw const PiccoException('invalid');
    }
    final digest = _hash(batch);
    var changed = false;
    final receipt = _journal.record(_hash([characterId, id]));
    final answer = await repository.database.transaction((tx) async {
      final previous = await receipt.get(tx);
      if (previous != null) {
        if (previous['digest'] != digest) throw const PiccoException('reused');
        return Map<String, Object?>.from(previous['answer']! as Map);
      }
      if (paused?.call() ?? false) throw const PiccoException('busy');
      final record = _characters.record(characterId);
      final raw = await record.get(tx);
      if (raw == null) throw const PiccoException('deleted');
      final current = Character.fromJson(raw);
      if (current.locked) throw const PiccoException('locked');
      final next = current.copy();

      if (full && current.system != GameSystem.dnd5e) {
        throw const PiccoException('locked');
      }
      final touched = <String>{};
      final resources = full ? <String, _Resource>{} : _resources(next);
      final rejected = full
          ? _changeFull(current, next, edits, touched)
          : _changeCounters(current, resources, edits);
      if (rejected != null) {
        if (full && utf8.encode(jsonEncode(rejected)).length > 98304) {
          throw const PiccoException('large');
        }
        return rejected;
      }
      if (paused?.call() ?? false) throw const PiccoException('busy');
      final now = DateTime.now().toUtc();
      stampCharacterChanges(before: current, after: next, now: now);
      if (full) _checkSnapshot(next);
      changed = true;

      final result = <String, Object?>{
        'ack': id,
        'sheet': full ? _reply(next, touched) : piccoSheet(next),
      };
      await _last.record(characterId).put(tx, {
        'operation': id,
        ...(full
            ? _fullUndo(current, next, touched, edits)
            : _counterUndo(current, next, resources, edits)),
      });
      await record.put(tx, next.toJson());
      await receipt.put(tx, {
        'digest': digest,
        'answer': result,
        'characterId': characterId,
        'at': now.toIso8601String(),
      });
      return result;
    });
    if (changed) await repository.syncTracker.markChanged();
    return answer;
  }
}

Json? _changeCounters(
  Character current,
  Map<String, _Resource> resources,
  Map<String, dynamic> edits,
) {
  final conflicts = <String>[];
  for (final entry in edits.entries) {
    final resource = resources[entry.key];
    final edit = entry.value;
    if (edit is! Map || edit['value'] is! int || edit['revision'] is! String) {
      throw const PiccoException('invalid');
    }
    if (resource == null ||
        resource.describe(current)['revision'] != edit['revision']) {
      conflicts.add(entry.key);
      continue;
    }
    final n = edit['value'] as int;
    if (n < 0 || n > (resource.max ?? 0x7fffffff)) {
      throw const PiccoException('invalid');
    }
    resource.write(n);
  }
  if (conflicts.isNotEmpty) {
    return <String, Object?>{
      'conflicts': conflicts,
      'sheet': piccoSheet(current),
    };
  }
  return null;
}

Json _counterUndo(
  Character current,
  Character next,
  Map<String, _Resource> resources,
  Map<String, dynamic> edits,
) {
  final after = _resources(next);
  return {
    'summary': [
      for (final k in edits.keys)
        '${resources[k]!.label}  ${resources[k]!.value} → ${after[k]!.value}',
    ].join('\n'),
    'revisions': {
      for (final k in edits.keys) k: after[k]!.describe(next)['revision'],
    },
    'fields': {
      for (final k in edits.keys)
        for (final field in resources[k]!.fields)
          if (current.fields.containsKey(field)) field: current.fields[field],
    },
  };
}
