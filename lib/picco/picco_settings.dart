import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sembast/sembast.dart';
import 'package:uuid/uuid.dart';

import '../data/sembast_character_repository.dart';
import '../models/character.dart';
import 'picco_archive.dart';
import 'picco_server.dart';

class PiccoSettings extends ChangeNotifier {
  PiccoSettings(this.repository);
  final SembastCharacterRepository repository;
  final server = PiccoServer();
  static const _vault = FlutterSecureStorage();
  static const _key = 'picco_key_v1';
  static final _pref = stringMapStoreFactory
      .store('picco_local')
      .record('pairing');
  String? id, address, error;
  String _token = '';
  bool active = false, busy = false, _closed = false;
  bool readOnly = true;
  String get config => jsonEncode({'ip': address, 'key': _token});

  Future<void> restore() async {
    if (!piccoSupported) return;
    await _run(() async {
      final pref = await _pref.get(repository.database);
      if (pref == null || _closed) return;
      id = pref['id'] as String;
      address = pref['ip'] as String;
      readOnly = pref['readOnly'] != false;
      _token = await _vault.read(key: _key) ?? '';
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
          'Controlla rete Wi-Fi, indirizzo e portachiavi locale. Le modifiche sul Picco restano in attesa.';
    } finally {
      busy = false;
      if (!_closed) notifyListeners();
    }
  }

  Future<void> _start() async {
    if (_closed) return;
    final archive = PiccoArchive(repository, id!, readOnly: readOnly);
    await archive.read();
    if (!(await localAddresses()).contains(address)) throw StateError('Wi-Fi');
    await server.start(archive, address!, _token);
    if (_closed) {
      await server.close();
      return;
    }
    active = true;
  }

  Future<void> enable(String selected, String ip, {required bool writable}) =>
      _run(() async {
        final token = const Uuid().v4().replaceAll('-', '');
        await _vault.write(key: _key, value: token);
        readOnly = !writable;
        await _pref.put(repository.database, {
          'id': selected,
          'ip': ip,
          'readOnly': readOnly,
        });
        id = selected;
        address = ip;
        _token = token;
        await _start();
      });

  Future<void> disable() => _run(() async {
    await server.close();
    active = false;
    await _pref.delete(repository.database);
    id = null;
    address = null;
    _token = '';
    await _vault.delete(key: _key);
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
  late final _data = (
    widget.settings.repository.watchCharacters().first,
    localAddresses(),
  ).wait;
  String? _id, _ip;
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
              'Saranno ripristinati i valori a sinistra.\n\n${last.summary}',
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
          builder: (_, child) => FutureBuilder<(List<CharacterSummary>, List<String>)>(
            future: _data,
            builder: (_, snap) {
              final characters = snap.data?.$1 ?? <CharacterSummary>[];
              final ips = snap.data?.$2 ?? <String>[];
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
                    'Richiede la patch CrossPoint. Condivide i contatori della scheda scelta. Usa solo una rete privata fidata. Il traffico HTTP non è cifrato.',
                  ),
                  if (!piccoSupported)
                    const Text('Disponibile nelle app native.')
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
                    Text(
                      s.active
                          ? 'In ascolto su ${s.address} · porta 47835'
                          : 'Sincronizzazione sospesa',
                    ),
                    if (s.active) ...[
                      const Text(
                        'Copia la configurazione in picco.txt sul lettore. Mantienila segreta. Lo scambio avviene dal selettore schede.',
                      ),
                      TextButton(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: s.config),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Configurazione copiata'),
                              ),
                            );
                          }
                        },
                        child: const Text('Copia configurazione'),
                      ),
                    ] else
                      TextButton(
                        onPressed: s.restore,
                        child: const Text('Riprova'),
                      ),
                    TextButton(
                      onPressed: _undo,
                      child: const Text('Annulla ultimo invio dal Picco'),
                    ),
                    OutlinedButton(
                      onPressed: s.disable,
                      child: const Text('Disattiva e revoca accesso'),
                    ),
                  ] else if (snap.hasError)
                    const Text('Rete non disponibile.')
                  else if (!snap.hasData)
                    const LinearProgressIndicator()
                  else if (ips.isEmpty || characters.isEmpty)
                    const Text('Servono una scheda e una rete locale IPv4.')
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
                    DropdownButton<String>(
                      isExpanded: true,
                      value: _ip ?? ips.first,
                      items: [
                        for (final ip in ips)
                          DropdownMenuItem(value: ip, child: Text(ip)),
                      ],
                      onChanged: (v) => setState(() => _ip = v),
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
                      'Si riattiva all’avvio sullo stesso indirizzo IP.',
                    ),
                    FilledButton(
                      onPressed: _id == null
                          ? null
                          : () => s.enable(
                              _id!,
                              _ip ?? ips.first,
                              writable: _writable,
                            ),
                      child: const Text('Attiva sincronizzazione'),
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
