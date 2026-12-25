import 'package:dnd_sheet_archive/data/local_archive_sync_store.dart';
import 'package:dnd_sheet_archive/data/sembast_character_repository.dart';
import 'package:dnd_sheet_archive/data/sheet_view_preferences.dart';
import 'package:dnd_sheet_archive/main.dart';
import 'package:dnd_sheet_archive/models/sheet_field.dart';
import 'package:dnd_sheet_archive/screens/sheet_screen.dart';
import 'package:dnd_sheet_archive/sync/archive_sync_tracker.dart';
import 'package:dnd_sheet_archive/sync/google_drive_sync_service.dart';
import 'package:dnd_sheet_archive/theme/sheet_palette.dart';
import 'package:dnd_sheet_archive/theme/theme_preferences.dart';
import 'package:dnd_sheet_archive/widgets/sheet_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  testWidgets(
    'appearance updates an open sheet and follows system brightness',
    (tester) async {
      final database = await databaseFactoryMemory.openDatabase('theme-app.db');
      addTearDown(database.close);
      final tracker = ArchiveSyncTracker.inMemory();
      final repository = SembastCharacterRepository(
        database,
        syncTracker: tracker,
      );
      final character = (await tester.runAsync(
        () => repository.createCharacter('Arannis'),
      ))!;
      final driveSync = GoogleDriveSyncService(
        LocalArchiveSyncStore(database),
        syncTracker: tracker,
      );
      final preferences = ThemePreferences.inMemory(theme: AppTheme.light);
      final sheetViewPreferences = SheetViewPreferences.inMemory();
      addTearDown(preferences.dispose);
      addTearDown(sheetViewPreferences.dispose);
      addTearDown(tracker.dispose);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.runAsync(SheetFieldDef.loadByPage);
      await tester.pumpWidget(
        DndSheetArchiveApp(
          repository: repository,
          driveSync: driveSync,
          themePreferences: preferences,
          sheetViewPreferences: sheetViewPreferences,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(character.name));
      // Navigation reads Sembast before the sheet starts loading its assets.
      // Alternate real I/O and frames until both stages have completed.
      for (var attempt = 0; attempt < 100; attempt++) {
        await tester.pump(const Duration(milliseconds: 20));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        if (find.byType(SheetPage).evaluate().length == 1) break;
      }
      expect(find.byType(SheetPage), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(SheetScreen), findsOneWidget);
      Future<void> choose(String label) async {
        await tester.tap(find.byTooltip('Aspetto'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(CheckedPopupMenuItem<AppTheme>, label),
        );
        await tester.pumpAndSettle();
      }

      SheetPalette palette() =>
          SheetPalette.of(tester.element(find.byType(SheetPage)));

      Image artwork() => tester.widget<Image>(
        find.descendant(
          of: find.byType(SheetArtwork),
          matching: find.byType(Image),
        ),
      );
      expect(palette(), SheetPalette.light);
      expect(artwork().color, isNull);
      await choose('Chiaro colorato');
      expect(palette(), SheetPalette.lightColored);
      expect(artwork().color, isNull);
      await choose('Scuro colorato');
      expect(palette(), SheetPalette.darkColored);
      await choose('Scuro');
      expect(palette(), SheetPalette.dark);
      expect(
        Theme.of(tester.element(find.byType(SheetScreen))).brightness,
        Brightness.dark,
      );
      expect(find.byType(SheetScreen), findsOneWidget);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await choose('Sistema');
      expect(
        Theme.of(tester.element(find.byType(SheetScreen))).brightness,
        Brightness.light,
      );
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(SheetScreen))).brightness,
        Brightness.dark,
      );
      driveSync.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
