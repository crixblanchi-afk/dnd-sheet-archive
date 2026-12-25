import 'package:dnd_sheet_archive/controllers/sheet_controller.dart';
import 'package:dnd_sheet_archive/data/character_repository.dart';
import 'package:dnd_sheet_archive/data/sheet_view_preferences.dart';
import 'package:dnd_sheet_archive/models/character.dart';
import 'package:dnd_sheet_archive/models/vertical_sheet_schema.dart';
import 'package:dnd_sheet_archive/theme/sheet_palette.dart';
import 'package:dnd_sheet_archive/widgets/compact_sheet_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repository extends CharacterRepository {
  @override
  Future<void> saveCharacter(Character character) async {}
  @override
  Future<void> createSnapshot(Character character, String reason) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<SheetController> open(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  SheetPalette palette = SheetPalette.light,
  Map<String, dynamic> fields = const {},
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final controller = SheetController(
    repository: _Repository(),
    character: Character(
      id: 'hero',
      name: 'Aeldrin',
      locked: false,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      fields: {
        'CharacterName': 'Aeldrin',
        'ClassLevel': 'Mago 3 · Ladro 2',
        'Race ': 'Alto elfo',
        'HPCurrent': '28',
        ...fields,
      },
    ),
  );
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(extensions: [palette]),
      home: Scaffold(
        body: CompactSheetView(
          controller: controller,
          speed: PageSpeed.instant,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}

Finder field(String key) => find.byKey(ValueKey('compact-$key'));

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> edit(WidgetTester tester, String name, String value) async {
  await tap(tester, field(name));
  await tester.enterText(find.byType(TextFormField), value);
  await tap(tester, find.text('Salva'));
}

void main() {
  testWidgets(
    'Long press manages shared comments and never activates the field',
    (tester) async {
      final sheet = await open(tester);
      final check = verticalDeathSaveSuccesses.first;
      for (final name in ['HPCurrent', check]) {
        Future<void> comment() async {
          await tester.longPress(field(name));
          await tester.pumpAndSettle();
          expect(find.text('Nota sul campo…'), findsOneWidget);
        }

        final before = sheet.valueFor(name);
        await comment();
        await tester.enterText(find.byType(TextField), 'Nota di prova');
        await tap(tester, find.text('Salva'));
        expect(sheet.commentFor(name), 'Nota di prova');
        expect(
          find.bySemanticsLabel(RegExp('Commento presente')),
          findsOneWidget,
        );

        await sheet.toggleLock();
        await tester.pumpAndSettle();
        await comment();
        expect(find.text('Nota di prova'), findsOneWidget);
        expect(find.text('Rimuovi'), findsNothing);
        expect(
          tester.widget<TextField>(find.byType(TextField)).readOnly,
          isTrue,
        );
        await tap(tester, find.text('Chiudi'));

        await sheet.toggleLock();
        await tester.pumpAndSettle();
        await comment();
        await tester.enterText(find.byType(TextField), 'Testo aggiornato');
        await tap(tester, find.text('Salva'));
        expect(sheet.commentFor(name), 'Testo aggiornato');
        await comment();
        await tap(tester, find.text('Rimuovi'));
        expect(sheet.commentFor(name), isNull);
        expect(
          find.bySemanticsLabel(RegExp('Commento presente')),
          findsNothing,
        );
        expect(sheet.valueFor(name), before);
      }
      await sheet.close();
    },
  );

  testWidgets(
    'Every D&D field is reachable, including all ten spell levels on a small screen',
    (tester) async {
      await open(
        tester,
        size: const Size(320, 640),
        palette: SheetPalette.lightColored,
      );
      final remaining = {
        ...allVerticalSheetFieldNames(),
        'CharacterName 2',
        for (var n = 1; n <= 3; n++) ...['PiccoRange$n', 'PiccoAmmo$n'],
      };
      void visit() {
        expect(tester.takeException(), isNull);
        remaining.removeWhere((name) => field(name).evaluate().isNotEmpty);
      }

      for (var i = 0; i < 9; i++) {
        visit();
        if (i == 3) {
          for (var level = 1; level < 10; level++) {
            await tap(tester, field('level-$level'));
            visit();
          }
        }
        await tap(tester, find.byTooltip('Successiva'));
      }
      expect(remaining, isEmpty);
      expect(field('HPCurrent'), findsOneWidget);
    },
  );

  testWidgets(
    'Editing, swipe, expertise, lock and original spell slot survive layout changes',
    (tester) async {
      final c = await open(tester, palette: SheetPalette.dark);
      await edit(tester, 'HPCurrent', '21');
      expect(c.valueFor('HPCurrent'), '21');
      await tester.drag(find.byType(PageView), const Offset(-240, 0));
      await tester.pumpAndSettle();
      final skill = verticalSkills.first.checkboxField;
      await tap(tester, field(skill));
      await tap(tester, field(skill));
      expect(c.valueFor(skill), 'expertise');
      await tap(tester, find.byTooltip('Successiva'));
      await edit(tester, 'PiccoAmmo2', '10');
      expect(c.valueFor('PiccoAmmo2'), '10');
      await tap(tester, find.byTooltip('Indice'));
      await tap(tester, find.text('Magia'));
      await tap(tester, field('level-3'));
      final spells = verticalSpellLevels[3].spells;
      await edit(tester, spells.last.nameField, 'Luce');
      await tap(tester, field(spells.last.preparedCheckbox!));
      expect(c.valueFor(spells.last.preparedCheckbox!), true);
      expect(c.valueFor(spells.last.nameField), 'Luce');
      expect(c.valueFor(spells.first.nameField), isNull);
      await tap(tester, find.byTooltip('Precedente'));
      expect(field('SpellSaveDC  2'), findsOneWidget);
      await tap(tester, find.byTooltip('Successiva'));
      expect(find.text('Luce'), findsOneWidget);
      await c.toggleLock();
      await tester.pumpAndSettle();
      await tap(tester, field(spells.last.preparedCheckbox!));
      expect(c.valueFor(spells.last.preparedCheckbox!), true);
      await tap(tester, field(spells.last.nameField));
      expect(find.text('Salva'), findsNothing);
      expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue);
    },
  );

  testWidgets(
    'D20 replaces footer, rolls remain on page change and expire after 20 seconds',
    (tester) async {
      await open(tester);
      await tap(tester, find.byTooltip('Apri lanciadadi'));
      expect(find.byTooltip('Successiva'), findsNothing);
      for (final n in [20, 6]) {
        await tap(tester, find.byKey(ValueKey('dice-button-$n')));
      }
      await tap(tester, find.byTooltip('Chiudi lanciadadi'));
      await tap(tester, find.byTooltip('Successiva'));
      expect(find.byKey(const ValueKey('dice-total')), findsOneWidget);
      await tester.pump(const Duration(seconds: 21));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('dice-total')), findsNothing);
      expect(find.byKey(const ValueKey('dice-roll-1')), findsNothing);
    },
  );
}
