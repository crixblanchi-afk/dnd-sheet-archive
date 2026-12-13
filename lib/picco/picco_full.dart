part of 'picco_archive.dart';

// Wire strings keep blank fields distinct from zero. Checkbox values use
// "0", "1" and "2" (expertise). Image fields are never writable.
String _wire(Character c, String key) {
  if (key.startsWith('note:')) return c.comments[key.substring(5)] ?? '';
  final value = c.fields[key];
  if (piccoFields[key] == true) {
    return value == 'expertise'
        ? '2'
        : value == true
        ? '1'
        : '0';
  }
  return value?.toString() ?? (key == 'CharacterName' ? c.name : '');
}

String _revision(Character c, String k) {
  final note = k.startsWith('note:');
  final clock = note ? 'comment:${k.substring(5)}' : 'field:$k';
  return _hash([
    c.id,
    k,
    _wire(c, k),
    (c.clocks[clock] ?? c.clockFloor).microsecondsSinceEpoch,
    if (characterNameFields.contains(k)) ...[
      c.name,
      c.fields['CharacterName'],
      c.fields['CharacterName 2'],
      c.clocks['name']?.microsecondsSinceEpoch,
    ],
  ]);
}

Json _row(Character c, String k) {
  final value = _wire(c, k);
  // ArduinoJson 7 stores individual string lengths in 16 bits.
  if (utf8.encode(value).length > 65535) throw const PiccoException('large');
  return {'value': value, 'revision': _revision(c, k)};
}

void _writeFull(Character c, String key, String value) {
  if (key.startsWith('note:')) {
    c.comments[key.substring(5)] = value;
  } else if (characterNameFields.contains(key)) {
    c.rename(value);
  } else if (piccoFields[key] == true) {
    if (value == '0') {
      c.fields.remove(key);
    } else if (value == '1') {
      c.fields[key] = true;
    } else if (value == '2' &&
        verticalSkills.any((s) => s.checkboxField == key)) {
      c.fields[key] = 'expertise';
    } else {
      throw const PiccoException('invalid');
    }
  } else if (value.isEmpty) {
    c.fields.remove(key);
  } else {
    c.fields[key] = value;
  }
}

void _checkLimits(Character c, Iterable<String> keys) {
  for (final pair in [
    ('HPCurrent', 'HPMax'),
    ('HPTemp', ''),
    for (int i = 19; i <= 27; i++) ('SlotsRemaining $i', 'SlotsTotal $i'),
  ]) {
    if (!keys.contains(pair.$1) && !keys.contains(pair.$2)) continue;
    int? read(String key) {
      final v = _wire(c, key).trim();
      if (v.isEmpty) return null;
      final n = int.tryParse(v);
      if (n == null || n < 0 || n > 0x7fffffff) {
        throw const PiccoException('range');
      }
      return n;
    }

    final max = read(pair.$2);
    if (max != null && (read(pair.$1) ?? 0) > max) {
      throw const PiccoException('range');
    }
    read(pair.$1);
  }
}

Character _undoFull(Character current, Map last) {
  final restored = current.copy();
  for (final e in (last['revisions'] as Map).entries) {
    final k = e.key as String;
    if (_revision(current, k) != e.value) throw const PiccoException('changed');
    final prev = (last['fields'] as Map)[k];
    if (k.startsWith('note:')) {
      if (prev == null) {
        restored.comments.remove(k.substring(5));
      } else {
        restored.comments[k.substring(5)] = prev as String;
      }
    } else if (prev == null) {
      restored.fields.remove(k);
    } else {
      restored.fields[k] = prev;
    }
  }
  if (last['name'] != null) restored.name = last['name'] as String;
  _checkLimits(restored, (last['fields'] as Map).keys.cast<String>());
  return restored;
}

extension _FullSheet on PiccoArchive {
  Future<Json> _readFull(Character c) async {
    final images = <String, String>{};
    for (final key in ['CharacterAppearanceImage', 'FactionSymbolImage']) {
      final ref = c.fields[key];
      if (ref is! String || ref.isEmpty) continue;
      final hash = _hash(ref);
      if (_pictures[key]?.$1 != hash) {
        final bytes = await repository.readImage(ref);
        if (bytes == null) continue;
        final source = img.decodeImage(bytes);
        if (source == null) continue;
        final thumb = img.copyResize(
          source,
          width: 96,
          height: 96,
          maintainAspect: true,
          backgroundColor: img.ColorRgb8(255, 255, 255),
        );
        final out = StringBuffer();
        int bits = 0;
        for (final pixel in thumb) {
          bits =
              (bits << 1) |
              ((pixel.aNormalized > .5 && pixel.luminanceNormalized < .55)
                  ? 1
                  : 0);
          if (pixel.x % 4 == 3) {
            out.write(bits.toRadixString(16));
            bits = 0;
          }
        }
        _pictures[key] = (hash, out.toString());
      }
      images[key] = _pictures[key]!.$2;
    }
    return _snapshot(c, images);
  }

  // Never read image files inside the database transaction. A 96x96 thumbnail
  // is always 2304 hexadecimal characters, so reserve that space for each reference.
  void _checkSnapshot(Character c) {
    _snapshot(c, {
      for (final k in ['CharacterAppearanceImage', 'FactionSymbolImage'])
        if (c.fields[k] is String && (c.fields[k] as String).isNotEmpty)
          k: '0' * 2304,
    });
  }

  Json _snapshot(Character c, Map<String, String> images) {
    final data = <String, Object?>{
      'layout': 2,
      'id': c.id,
      'name': c.name,
      'locked': readOnly || c.locked,
      'images': images,
      'resources': {
        for (final k in piccoFields.keys) k: _row(c, k),
        for (final k in c.comments.keys)
          if (piccoFields.containsKey(k)) 'note:$k': _row(c, 'note:$k'),
      },
    };
    if (utf8.encode(jsonEncode(data)).length > 98304) {
      throw const PiccoException('large');
    }
    return data;
  }
}

Json _reply(Character c, Iterable<String> keys) => {
  'layout': 2,
  'id': c.id,
  'name': c.name,
  'locked': c.locked,
  'resources': {for (final k in keys) k: _row(c, k)},
};

Json? _changeFull(
  Character current,
  Character next,
  Map<String, dynamic> edits,
  Set<String> touched,
) {
  final conflicts = <String>[];

  for (final entry in edits.entries) {
    final key = entry.key, edit = entry.value;
    final field = key.startsWith('note:') ? key.substring(5) : key;
    if (!piccoFields.containsKey(field) ||
        edit is! Map ||
        edit['value'] is! String ||
        edit['revision'] is! String) {
      throw const PiccoException('invalid');
    }
    final v = edit['value'] as String;
    if (v.contains('\u0000') || utf8.encode(v).length > 4096) {
      throw const PiccoException('invalid');
    }
    if (edit['revision'] != _revision(current, key)) conflicts.add(key);
    if (characterNameFields.contains(key)) {
      if (touched.contains('CharacterName')) {
        throw const PiccoException('invalid');
      }
      touched.addAll(characterNameFields);
    } else {
      touched.add(key);
    }
    _writeFull(next, key, v);
  }
  if (conflicts.isNotEmpty) {
    return {'conflicts': conflicts, 'sheet': _reply(current, conflicts)};
  }
  try {
    _checkLimits(next, edits.keys);
  } on PiccoException catch (e) {
    if (e.code != 'range') rethrow;
    return {
      'range': true,
      'sheet': _reply(current, [
        'HPMax',
        'HPCurrent',
        'HPTemp',
        for (int i = 19; i <= 27; i++) ...[
          'SlotsTotal $i',
          'SlotsRemaining $i',
        ],
      ]),
    };
  }

  return null;
}

Json _fullUndo(
  Character current,
  Character next,
  Set<String> touched,
  Map<String, dynamic> edits,
) => {
  'layout': 2,
  'summary': edits.keys.join(', '),
  if (touched.contains('CharacterName')) 'name': current.name,
  'fields': {
    for (final k in touched)
      k: k.startsWith('note:')
          ? current.comments[k.substring(5)]
          : current.fields[k],
  },
  'revisions': {for (final k in touched) k: _revision(next, k)},
};
