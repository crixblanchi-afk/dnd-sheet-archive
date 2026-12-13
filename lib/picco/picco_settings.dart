import 'dart:async';
import 'package:flutter/material.dart';
import 'package:sembast/sembast.dart';

import '../data/sembast_character_repository.dart';
import '../models/character.dart';
import 'picco_archive.dart';
import 'picco_ble.dart';

class PiccoSettings extends ChangeNotifier {
  PiccoSettings(this.repository);
  final SembastCharacterRepository repository;
  final server = PiccoBle();
  static final _pref = stringMapStoreFactory
      .store('picco_local')
      .record('blePairing');
  String? id, address, error;
  String status = '';
  bool busy = false, _closed = false;
  bool readOnly = true;
  Future<void> restore() async {
    if (!piccoSupported) return;
    await _run(() async {
      final pref = await _pref.get(repository.database);
      if (pref == null || _closed) return;
      id = pref['id'] as String;
      address = pref['address'] as String;
      readOnly = pref['readOnly'] != false;
      await _start();
    });
  }

  Future<void> _run(Future<void> Function() work) async {
    if (busy || _closed) return;
    busy = true;
    notifyListeners();
    try {
      error = null;
      await work();
    } catch (_) {
      error =
          'Controlla il Bluetooth e i permessi Android. Le modifiche sul Picco restano in attesa.';
    } finally {
      busy = false;
      if (!_closed) notifyListeners();
    }
  }

  Future<void> _start() async {
    if (_closed) return;
    final archive = PiccoArchive(
      repository,
      id!,
      readOnly: readOnly,
      allowFull: true,
    );

    if (_closed) return;
    status = 'Connessione Bluetooth…';
    await server.start(
      archive,
      address,
      (mac) async {
        if (_closed || id == null) throw StateError('closed');
        await _pref.put(repository.database, {
          'id': id,
          'address': mac,
          'readOnly': readOnly,
        });
        address = mac;
      },
      (message) {
        if (_closed) return;
        status = message;
        notifyListeners();
      },
    );
  }

  Future<void> enable(String selected, {required bool writable}) =>
      _run(() async {
        readOnly = !writable;
        id = selected;
        address = null;
        await _start();
      });
  Future<void> retry() => _run(() async {
    await server.close();
    await _start();
  });
  Future<void> disable() => _run(() async {
    await server.close();
    await _pref.delete(repository.database);
    id = null;
    address = null;
    status = '';
  });

  @override
  void dispose() {
    _closed = true;
    unawaited(server.close());
    super.dispose();
  }
}

class PiccoDialog extends StatefulWidget {
  const PiccoDialog({super.key, required this.settings});
  final PiccoSettings settings;
  @override
  State<PiccoDialog> createState() => _PiccoDialogState();
}

class _PiccoDialogState extends State<PiccoDialog> {
  late final _data = widget.settings.repository.watchCharacters().first;
  String? _id;
  bool _writable = false;

  Future<void> _undo() async {
    final settings = widget.settings;
    final archive = PiccoArchive(settings.repository, settings.id!);
    String message;
    try {
      final last = await archive.lastChange();
      if (!mounted) return;
      if (last == null) {
        message = 'Nessun invio da annullare.';
      } else {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            scrollable: true,
            title: const Text('Annullare l’ultimo invio?'),
            content: Text(
              'Saranno ripristinati i valori precedenti dei campi indicati.\n\n${last.summary}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Indietro'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Ripristina'),
              ),
            ],
          ),
        );
        if (ok != true || !mounted) return;
        await archive.undo(last.operation);
        message = 'Valori ripristinati.';
      }
    } on PiccoException {
      message = 'Scheda cambiata, bloccata o eliminata. Ripristino annullato.';
    } catch (_) {
      message = 'Errore di archiviazione. Verifica la scheda.';
    }
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return AlertDialog(
      title: const Text('Impostazioni'),
      scrollable: true,
      content: SizedBox(
        width: 420,
        child: ListenableBuilder(
          listenable: s,
          builder: (_, child) => FutureBuilder<List<CharacterSummary>>(
            future: _data,
            builder: (_, snap) {
              final characters = snap.data ?? <CharacterSummary>[];
              final paired = s.id != null;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'BOOX Picco · sperimentale',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Sul Picco apri D&D / Daggerheart e tocca Sync Bluetooth. Inserisci su Android il PIN del lettore entro 90 secondi. La scheda rimane sulla SD anche dopo la disattivazione.',
                  ),
                  if (!piccoSupported)
                    const Text(
                      'Disponibile su Android con firmware Picco dedicato.',
                    )
                  else if (s.busy)
                    const LinearProgressIndicator()
                  else if (paired) ...[
                    Text(
                      s.readOnly ? 'Sola lettura' : 'Modifica dal Picco attiva',
                    ),
                    Text(
                      characters.where((c) => c.id == s.id).firstOrNull?.name ??
                          'Scheda associata',
                    ),
                    Text(s.status),
                    TextButton(
                      onPressed: s.retry,
                      child: const Text('Riconnetti'),
                    ),
                    TextButton(
                      onPressed: _undo,
                      child: const Text('Annulla ultimo invio dal Picco'),
                    ),
                    OutlinedButton(
                      onPressed: s.disable,
                      child: const Text('Disattiva sincronizzazione'),
                    ),
                  ] else if (snap.hasError)
                    const Text('Archivio non disponibile.')
                  else if (!snap.hasData)
                    const LinearProgressIndicator()
                  else if (characters.isEmpty)
                    const Text('Crea prima una scheda.')
                  else ...[
                    DropdownButton<String>(
                      isExpanded: true,
                      value: _id,
                      hint: const Text('Scegli scheda'),
                      items: [
                        for (final c in characters)
                          DropdownMenuItem(
                            value: c.id,
                            child: Text(
                              c.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() => _id = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Consenti modifiche dal Picco'),
                      subtitle: Text(
                        _writable ? 'Scambio bidirezionale' : 'Sola lettura',
                      ),
                      value: _writable,
                      onChanged: (v) => setState(() => _writable = v),
                    ),
                    const Text(
                      'La sincronizzazione riprende nel selettore schede. Puoi usare il Picco anche con l’app chiusa.',
                    ),
                    FilledButton(
                      onPressed: _id == null
                          ? null
                          : () => s.enable(_id!, writable: _writable),
                      child: const Text('Associa via Bluetooth'),
                    ),
                  ],
                  if (s.error != null) Text(s.error!),
                ],
              );
            },
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Chiudi'),
        ),
      ],
    );
  }
}
