import 'dart:typed_data';

import 'package:sembast/sembast.dart';
import 'package:uuid/uuid.dart';

import '../models/character.dart';
import '../models/character_edits.dart';
import '../models/character_merge.dart';
import '../models/character_version.dart';
import '../models/game_system.dart';
import '../models/image_payload.dart';
import '../models/snapshot_policy.dart';
import '../sync/archive_sync_tracker.dart';
import 'blob_store.dart';
import 'character_repository.dart';

class SembastCharacterRepository extends CharacterRepository {
  SembastCharacterRepository(
    this.database, {
    Uuid? uuid,
    ArchiveSyncTracker? syncTracker,
    DateTime Function()? now,
  }) : _uuid = uuid ?? const Uuid(),
       syncTracker = syncTracker ?? ArchiveSyncTracker.inMemory(),
       _now = now ?? DateTime.now;

  final Database database;
  final Uuid _uuid;
  final DateTime Function() _now;
  final ArchiveSyncTracker syncTracker;
  final _characters = stringMapStoreFactory.store('characters');
  final _versions = stringMapStoreFactory.store('versions');
  final _tombstones = stringMapStoreFactory.store('sync_tombstones');
  late final BlobStore blobStore = BlobStore(database, now: _now);

  @override
  Future<Uint8List?> readImage(Object? value) async => isBlobReference(value)
      ? blobStore.read(value! as String)
      : decodeInlineImage(value);

  @override
  Future<String> storeImage(Uint8List bytes) => blobStore.write(bytes);

  @override
  Stream<List<CharacterSummary>> watchCharacters() => _characters
      .query(finder: Finder(sortOrders: [SortOrder('updatedAt', false)]))
      .onSnapshots(database)
      .map(
        (records) => [
          for (final record in records)
            ?CharacterSummary.tryFromJson(record.value),
        ],
      );

  @override
  Future<Character?> getCharacter(String id) async {
    final value = await _characters.record(id).get(database);
    return value == null ? null : Character.fromJson(value);
  }

  @override
  Stream<Character?> watchCharacter(String id) => _characters
      .record(id)
      .onSnapshot(database)
      .map(
        (record) => record == null ? null : Character.fromJson(record.value),
      );

  @override
  Future<Character> createCharacter(
    String name, {
    GameSystem system = GameSystem.dnd5e,
    DaggerheartClass? daggerheartClass,
  }) async {
    final now = _now().toUtc();
    final trimmed = name.trim();
    final character = Character(
      id: _uuid.v4(),
      name: trimmed,
      createdAt: now,
      updatedAt: now,
      locked: false,
      system: system,
      daggerheartClass: daggerheartClass,
    );
    character.rename(character.name);
    stampCharacterChanges(before: null, after: character, now: now);
    await database.transaction((transaction) async {
      await _characters
          .record(character.id)
          .put(transaction, character.toJson());
      await _tombstones.record(character.id).delete(transaction);
    });
    await syncTracker.markChanged();
    return character;
  }

  @override
  Future<void> saveCharacter(Character character) async {
    await database.transaction((transaction) async {
      final previous = await _characters.record(character.id).get(transaction);
      stampCharacterChanges(
        before: previous == null ? null : Character.tryFromJson(previous),
        after: character,
        now: _now(),
      );
      await _characters
          .record(character.id)
          .put(transaction, character.toJson());
      await _tombstones.record(character.id).delete(transaction);
      if (_droppedImages(previous, character.fields)) {
        await blobStore.collectGarbage(transaction);
      }
    });
    await syncTracker.markChanged();
  }

  @override
  Future<Character> saveCharacterEdits(
    Character character,
    Character base,
  ) async {
    late Character saved;
    await database.transaction((transaction) async {
      final json = await _characters.record(character.id).get(transaction);
      if (json == null) {
        throw StateError(
          'Il personaggio è stato eliminato su un altro dispositivo.',
        );
      }
      final current = Character.fromJson(json);
      saved = applyCharacterEdits(
        base: base,
        edited: character,
        current: current,
      );
      stampCharacterChanges(before: current, after: saved, now: _now());
      await _characters.record(saved.id).put(transaction, saved.toJson());
      if (_droppedImages(json, saved.fields)) {
        await blobStore.collectGarbage(transaction);
      }
    });
    await syncTracker.markChanged();
    return saved;
  }

  @override
  Future<void> renameCharacter(String id, String newName) async {
    final character = await getCharacter(id);
    if (character == null) return;
    final base = character.copy();
    character.rename(newName.trim());
    await saveCharacterEdits(character, base);
  }

  @override
  Future<void> deleteCharacter(String id) async {
    await database.transaction((transaction) async {
      await _characters.record(id).delete(transaction);
      await stringMapStoreFactory
          .store('picco_last_v1')
          .record(id)
          .delete(transaction);
      await stringMapStoreFactory
          .store('picco_receipts_v1')
          .delete(
            transaction,
            finder: Finder(filter: Filter.equals('characterId', id)),
          );
      await _versions.delete(
        transaction,
        finder: Finder(filter: Filter.equals('characterId', id)),
      );
      await _tombstones.record(id).put(transaction, {
        'deletedAt': _now().toUtc().toIso8601String(),
      });
      await blobStore.collectGarbage(transaction);
    });
    await syncTracker.markChanged();
  }

  @override
  Future<List<VersionMeta>> listVersions(String characterId) async {
    final records = await _versions.find(
      database,
      finder: Finder(
        filter: Filter.equals('characterId', characterId),
        sortOrders: [SortOrder('createdAt', false)],
      ),
    );
    final versions = <VersionMeta>[];
    for (final record in records) {
      final createdAtValue = record.value['createdAt'];
      final reason = record.value['reason'];
      final createdAt = createdAtValue is String
          ? DateTime.tryParse(createdAtValue)
          : null;
      if (createdAt == null || reason is! String) continue;
      versions.add(
        VersionMeta(id: record.key, createdAt: createdAt, reason: reason),
      );
    }
    return versions;
  }

  @override
  Future<CharacterVersion?> getVersion(String versionId) async {
    final value = await _versions.record(versionId).get(database);
    return value == null ? null : CharacterVersion.fromJson(value);
  }

  @override
  Future<void> createSnapshot(Character character, String reason) async {
    final now = _now().toUtc();
    await database.transaction((transaction) async {
      var versionId = _uuid.v4();
      var createdAt = now;
      if (isAutomaticSnapshot(reason)) {
        final records = await _versions.find(
          transaction,
          finder: Finder(
            filter: Filter.equals('characterId', character.id),
            sortOrders: [SortOrder('createdAt', false)],
          ),
        );
        for (final record in records) {
          final previous = CharacterVersion.fromJson(record.value);
          if (!isAutomaticSnapshot(previous.reason)) continue;
          final age = now.difference(previous.createdAt);
          if (!age.isNegative && age < automaticSnapshotWindow) {
            versionId = previous.id;
            // La finestra resta ancorata all'apertura dello snapshot: se
            // scorresse a ogni aggiornamento, chi modifica la scheda tutti i
            // giorni resterebbe per sempre con una sola versione.
            createdAt = previous.createdAt;
          }
          break;
        }
      }
      final version = CharacterVersion.fromCharacter(
        character,
        id: versionId,
        reason: reason,
        createdAt: createdAt,
        // L'ancora della finestra resta ferma, ma il merge deve poter dire
        // quale aggiornamento dello snapshot è il più recente.
        updatedAt: now,
      );
      await _versions.record(version.id).put(transaction, version.toJson());
      await _pruneSnapshots(transaction, character.id);
    });
    await syncTracker.markChanged();
  }

  Future<void> _pruneSnapshots(
    DatabaseClient client,
    String characterId,
  ) async {
    final records = await _versions.find(
      client,
      finder: Finder(
        filter: Filter.equals('characterId', characterId),
        sortOrders: [SortOrder('createdAt', false)],
      ),
    );
    var pruned = false;
    for (final record in records.skip(maxSnapshotsPerCharacter)) {
      await _versions.record(record.key).delete(client);
      pruned = true;
    }
    if (pruned) await blobStore.collectGarbage(client);
  }

  /// Vero se il salvataggio ha smesso di citare un'immagine citata prima.
  ///
  /// Un'immagine sostituita può restare viva in una versione, quindi la
  /// raccolta vera la decide `BlobStore`: qui serve solo sapere se vale la
  /// pena interrogarlo, per non farlo a ogni battuta di tasto.
  bool _droppedImages(
    Map<String, Object?>? previous,
    Map<String, Object?> current,
  ) {
    final fields = previous?['fields'];
    if (fields is! Map) return false;
    final live = blobReferencesIn(current).toSet();
    return blobReferencesIn(
      objectMapFromJson(fields),
    ).any((reference) => !live.contains(reference));
  }

  @override
  Future<void> restoreVersion(String characterId, String versionId) async {
    await database.transaction((transaction) async {
      final liveJson = await _characters.record(characterId).get(transaction);
      final versionJson = await _versions.record(versionId).get(transaction);
      if (liveJson == null || versionJson == null) {
        throw StateError('Character or version not found');
      }
      final live = Character.fromJson(liveJson);
      final version = CharacterVersion.fromJson(versionJson);
      if (version.characterId != characterId) {
        throw StateError('Version belongs to another character');
      }
      final backup = CharacterVersion.fromCharacter(
        live,
        id: _uuid.v4(),
        reason: 'pre-restore',
        createdAt: _now().toUtc(),
      );
      await _versions.record(backup.id).put(transaction, backup.toJson());
      final restored = live.copy()
        ..locked = version.locked
        ..fields.clear()
        ..fields.addAll(version.fields)
        ..comments.clear()
        ..comments.addAll(version.comments);
      restored.rename(version.name);
      stampCharacterChanges(before: live, after: restored, now: _now());
      await _characters.record(characterId).put(transaction, restored.toJson());
      await _pruneSnapshots(transaction, characterId);
    });
    await syncTracker.markChanged();
  }
}
