import 'package:dnd_sheet_archive/data/local_archive_sync_store.dart';
import 'package:dnd_sheet_archive/data/sembast_character_repository.dart';
import 'package:dnd_sheet_archive/screens/character_list_screen.dart';
import 'package:dnd_sheet_archive/sync/google_drive_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  testWidgets('il selettore apre Impostazioni senza attivare il Picco', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = await databaseFactoryMemory.openDatabase('picco-dialog.db');
    addTearDown(db.close);
    final repo = SembastCharacterRepository(db);
    await tester.runAsync(() => repo.createCharacter('Aeldrin'));
    final drive = GoogleDriveSyncService(
      LocalArchiveSyncStore(db),
      syncTracker: repo.syncTracker,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterListScreen(repository: repo, driveSync: drive),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Impostazioni'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('BOOX Picco · sperimentale'), findsOneWidget);
    expect(find.text('Copia configurazione'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Chiudi'));
    await tester.pumpAndSettle();
    expect(find.text('Aeldrin'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    drive.dispose();
  });
}
