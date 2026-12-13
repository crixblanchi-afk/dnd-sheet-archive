import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/character_repository.dart';
import '../data/sembast_character_repository.dart';
import '../export/character_pdf_exporter.dart';
import '../models/character.dart';
import '../models/daggerheart_card.dart';
import '../models/game_system.dart';
import '../picco/picco_settings.dart';
import '../sync/google_drive_sync_service.dart';
import '../widgets/character_export_dialog.dart';
import '../widgets/version_history_sheet.dart';
import '../widgets/theme_mode_button.dart';
import 'sheet_screen.dart';

enum _CharacterAction { export, rename, history, delete }

enum _DriveAction { sync, signOut }

class CharacterListScreen extends StatefulWidget {
  const CharacterListScreen({
    super.key,
    required this.repository,
    required this.driveSync,
    this.pdfExporter,
  });

  final CharacterRepository repository;
  final GoogleDriveSyncService driveSync;
  final CharacterPdfExporter? pdfExporter;

  @override
  State<CharacterListScreen> createState() => _CharacterListScreenState();
}

class _CharacterListScreenState extends State<CharacterListScreen> {
  static final _updatedAtFormat = DateFormat('dd/MM/yyyy, HH:mm');

  CharacterRepository get repository => widget.repository;
  PiccoSettings? _picco;

  @override
  void initState() {
    super.initState();
    final repo = repository;
    if (repo is SembastCharacterRepository) {
      _picco = PiccoSettings(repo)..restore();
    }
  }

  @override
  void dispose() {
    _picco?.dispose();
    super.dispose();
  }

  late final _pdfExporter =
      widget.pdfExporter ??
      CharacterPdfExporter(readImage: repository.readImage);
  bool _exporting = false;
  int _exported = 0;
  int _exportTotal = 0;

  // Creare lo stream in `build` farebbe disiscrivere e rieseguire la query
  // sembast a ogni ricostruzione della schermata.
  late final Stream<List<CharacterSummary>> _characters = repository
      .watchCharacters();

  Future<String?> _askName(
    BuildContext context, {
    String initialValue = '',
    required String title,
  }) async {
    final controller = TextEditingController(text: initialValue);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Nome'),
          onSubmitted: (value) {
            if (value.trim().isNotEmpty) Navigator.pop(context, value.trim());
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                Navigator.pop(context, controller.text.trim());
              }
            },
            child: const Text('Salva'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _open(BuildContext context, Character character) async {
    _picco?.server.paused = true;
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SheetScreen(
            character: character,
            repository: repository,
            driveSync: widget.driveSync,
          ),
        ),
      );
    } finally {
      _picco?.server.paused = false;
    }
  }

  Future<void> _create(BuildContext context) async {
    final draft = await showDialog<_NewCharacterDraft>(
      context: context,
      builder: (_) => const _CreateCharacterDialog(),
    );
    if (draft == null || !context.mounted) return;
    final character = await repository.createCharacter(
      draft.name,
      system: draft.system,
      daggerheartClass: draft.daggerheartClass,
    );
    if (context.mounted) await _open(context, character);
  }

  Future<void> _action(
    BuildContext context,
    CharacterSummary item,
    _CharacterAction action,
  ) async {
    switch (action) {
      case _CharacterAction.export:
        await _export([item.id]);
      case _CharacterAction.rename:
        final name = await _askName(
          context,
          initialValue: item.name,
          title: 'Rinomina personaggio',
        );
        if (name != null) await repository.renameCharacter(item.id, name);
      case _CharacterAction.history:
        if (!context.mounted) return;
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          constraints: const BoxConstraints(maxHeight: 620),
          builder: (_) =>
              VersionHistorySheet(characterId: item.id, repository: repository),
        );
      case _CharacterAction.delete:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Eliminare il personaggio?'),
            content: Text(
              '“${item.name}” e tutta la sua cronologia verranno eliminati.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Annulla'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Elimina'),
              ),
            ],
          ),
        );
        if (confirmed == true) await repository.deleteCharacter(item.id);
    }
  }

  Future<void> _export([List<String>? ids]) async {
    if (_exporting) return;
    setState(() {
      _exporting = true;
      _exported = 0;
      _exportTotal = 0;
    });
    try {
      if (ids == null) {
        final summaries = await repository.watchCharacters().first;
        if (!mounted) return;
        if (summaries.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Nessuna scheda da esportare.')),
          );
          return;
        }
        ids = await showDialog<List<String>>(
          context: context,
          builder: (_) => CharacterExportDialog(characters: summaries),
        );
      }
      if (ids == null || ids.isEmpty || !mounted) return;
      final characters = <Character>[];
      for (final id in ids) {
        final character = await repository.getCharacter(id);
        if (character == null) {
          throw StateError('Una scheda selezionata è stata eliminata.');
        }
        characters.add(character);
      }
      setState(() => _exportTotal = characters.length);
      final saved = await _pdfExporter.exportCharacters(
        characters,
        onProgress: (done, total) {
          if (mounted) setState(() => _exported = done);
        },
      );
      if (saved && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              characters.length == 1
                  ? 'Scheda esportata in PDF compilabile.'
                  : '${characters.length} schede esportate in PDF compilabile.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Esportazione PDF non riuscita. Riprova.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _exporting = false;
          _exported = 0;
          _exportTotal = 0;
        });
      }
    }
  }

  Widget _exportAction() => _exporting
      ? Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Center(
            child: Tooltip(
              message: _exportTotal > 1
                  ? 'Esportazione in corso: $_exported di $_exportTotal schede'
                  : 'Esportazione in corso',
              child: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  // Su una sola scheda, o sul Web dove `compute` gira sul
                  // thread della UI, non arriva nessun avanzamento: meglio
                  // l'indeterminato di una barra ferma a zero.
                  value: _exportTotal > 1 && _exported > 0
                      ? _exported / _exportTotal
                      : null,
                ),
              ),
            ),
          ),
        )
      : IconButton(
          tooltip: 'Esporta schede in PDF',
          icon: const Icon(Icons.picture_as_pdf_outlined),
          onPressed: _export,
        );

  Future<void> _performDriveAction(_DriveAction action) async {
    if (action == _DriveAction.signOut) {
      await widget.driveSync.signOut();
      return;
    }
    try {
      final result = await widget.driveSync.sync();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Google Drive sincronizzato: ${result.characters} schede, '
            '${result.versions} versioni.',
          ),
        ),
      );
    } on GoogleDriveSignInRequired {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Accesso Google annullato.')),
      );
    } on GoogleDriveConfigurationMissing {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Configura Google Drive'),
          content: const Text(
            'Questa build non contiene il client OAuth Google. Consulta la '
            'sezione “Google Drive” del README e avvia la build con il '
            'relativo --dart-define.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.driveSync.errorMessage ??
                'Sincronizzazione con Google Drive non riuscita.',
          ),
        ),
      );
    }
  }

  // Il servizio Drive notifica a ogni cambio di stato e a ogni modifica in
  // sospeso: ascoltarlo dalla schermata ricostruiva anche la lista, con la sua
  // query sembast. Qui dentro si ridisegna solo l'icona.
  Widget _driveAction() => ListenableBuilder(
    listenable: widget.driveSync,
    builder: (context, _) => _driveButton(),
  );

  Widget _driveButton() {
    if (widget.driveSync.state == GoogleDriveSyncState.syncing) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 18),
        child: Center(
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }
    final user = widget.driveSync.currentUser;
    final icon = switch (widget.driveSync.state) {
      GoogleDriveSyncState.success => Icons.cloud_done_outlined,
      GoogleDriveSyncState.error ||
      GoogleDriveSyncState.configurationMissing => Icons.cloud_off_outlined,
      _ => Icons.cloud_sync_outlined,
    };
    return PopupMenuButton<_DriveAction>(
      tooltip: 'Sincronizzazione Google Drive',
      icon: Icon(icon),
      onSelected: _performDriveAction,
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: _DriveAction.sync,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.sync),
            title: Text('Sincronizza ora'),
          ),
        ),
        if (widget.driveSync.isConnected) ...[
          if (user != null)
            PopupMenuItem<_DriveAction>(
              enabled: false,
              child: Text(user.email, overflow: TextOverflow.ellipsis),
            ),
          const PopupMenuItem(
            value: _DriveAction.signOut,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.logout),
              title: Text('Disconnetti Google'),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Archivio Schede'),
      actions: [
        _exportAction(),
        const ThemeModeButton(),
        _driveAction(),
        if (_picco case final settings?)
          IconButton(
            tooltip: 'Impostazioni',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => PiccoDialog(settings: settings),
            ),
          ),
      ],
    ),
    body: StreamBuilder<List<CharacterSummary>>(
      stream: _characters,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final characters = snapshot.data!;
        if (characters.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'Nessun personaggio.\nTocca + per creare la prima scheda.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 88),
          itemCount: characters.length,
          itemBuilder: (context, index) {
            final item = characters[index];
            return ListTile(
              leading: CircleAvatar(
                child: Icon(
                  item.locked
                      ? Icons.lock
                      : item.system == GameSystem.daggerheart
                      ? Icons.style_outlined
                      : Icons.person,
                ),
              ),
              title: Text(item.name),
              subtitle: Text(
                '${item.systemSubtitle} · Modificato il '
                '${_updatedAtFormat.format(item.updatedAt.toLocal())}',
              ),
              onTap: () async {
                final character = await repository.getCharacter(item.id);
                if (character != null && context.mounted) {
                  await _open(context, character);
                }
              },
              trailing: PopupMenuButton<_CharacterAction>(
                onSelected: (action) => _action(context, item, action),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: _CharacterAction.export,
                    enabled: !_exporting,
                    child: const Text('Esporta PDF'),
                  ),
                  const PopupMenuItem(
                    value: _CharacterAction.rename,
                    child: Text('Rinomina'),
                  ),
                  const PopupMenuItem(
                    value: _CharacterAction.history,
                    child: Text('Cronologia versioni'),
                  ),
                  const PopupMenuItem(
                    value: _CharacterAction.delete,
                    child: Text('Elimina'),
                  ),
                ],
              ),
            );
          },
        );
      },
    ),
    floatingActionButton: FloatingActionButton(
      onPressed: () => _create(context),
      tooltip: 'Nuovo personaggio',
      child: const Icon(Icons.add),
    ),
  );
}

class _NewCharacterDraft {
  const _NewCharacterDraft({
    required this.name,
    required this.system,
    this.daggerheartClass,
  });

  final String name;
  final GameSystem system;
  final DaggerheartClass? daggerheartClass;
}

class _CreateCharacterDialog extends StatefulWidget {
  const _CreateCharacterDialog();

  @override
  State<_CreateCharacterDialog> createState() => _CreateCharacterDialogState();
}

class _CreateCharacterDialogState extends State<_CreateCharacterDialog> {
  final _nameController = TextEditingController();
  GameSystem _system = GameSystem.dnd5e;
  DaggerheartClass _daggerheartClass = DaggerheartClass.bard;

  void _submit() {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) return;
    Navigator.pop(
      context,
      _NewCharacterDraft(
        name: trimmed,
        system: _system,
        daggerheartClass: _system == GameSystem.daggerheart
            ? _daggerheartClass
            : null,
      ),
    );
  }

  String _classMenuLabel(DaggerheartClass cls) {
    if (cls.domains.isEmpty) return cls.label;
    final domains = cls.domains
        .map((d) => daggerheartDomainLabels[d] ?? d)
        .join(' & ');
    return '${cls.label} ($domains)';
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Nuovo personaggio'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<GameSystem>(
            key: const ValueKey('new-character-system'),
            segments: const [
              ButtonSegment<GameSystem>(
                value: GameSystem.dnd5e,
                label: Text('D&D 5e'),
                icon: Icon(Icons.shield_outlined),
              ),
              ButtonSegment<GameSystem>(
                value: GameSystem.daggerheart,
                label: Text('Daggerheart'),
                icon: Icon(Icons.style_outlined),
              ),
            ],
            selected: {_system},
            onSelectionChanged: (selection) {
              setState(() => _system = selection.first);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('new-character-name'),
            controller: _nameController,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nome'),
            onSubmitted: (_) => _submit(),
          ),
          if (_system == GameSystem.daggerheart) ...[
            const SizedBox(height: 16),
            DropdownButtonFormField<DaggerheartClass>(
              key: const ValueKey('new-character-dh-class'),
              initialValue: _daggerheartClass,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Scheda di classe'),
              items: [
                for (final cls in DaggerheartClass.values)
                  DropdownMenuItem<DaggerheartClass>(
                    value: cls,
                    child: Text(
                      _classMenuLabel(cls),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _daggerheartClass = value);
              },
            ),
          ],
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annulla'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Salva')),
    ],
  );

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }
}
