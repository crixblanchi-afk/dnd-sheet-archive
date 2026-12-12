import 'package:dnd_sheet_archive/controllers/daggerheart_deck.dart';
import 'package:dnd_sheet_archive/controllers/sheet_controller.dart';
import 'package:dnd_sheet_archive/data/character_repository.dart';
import 'package:dnd_sheet_archive/data/sheet_view_preferences.dart';
import 'package:dnd_sheet_archive/models/character.dart';
import 'package:dnd_sheet_archive/models/daggerheart_card.dart';
import 'package:dnd_sheet_archive/models/game_system.dart';
import 'package:dnd_sheet_archive/models/sheet_field.dart';
import 'package:dnd_sheet_archive/widgets/daggerheart_cards_page.dart';
import 'package:dnd_sheet_archive/widgets/daggerheart_vertical_sheet_view.dart';
import 'package:dnd_sheet_archive/widgets/vertical_sheet_view.dart';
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

SheetController _controller({bool dh = true}) {
  final controller = SheetController(
    repository: _Repository(),
    character: Character(
      id: 'test',
      name: 'Test',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      locked: false,
      system: dh ? GameSystem.daggerheart : GameSystem.dnd5e,
      daggerheartClass: DaggerheartClass.ranger,
    ),
  );
  addTearDown(controller.dispose);
  return controller;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Domain level, tier bonuses, Vault swaps and Stress are checked before spending',
    () async {
      final catalog = await DaggerheartCardDef.loadCatalog();
      final c = _controller();
      final deck = DaggerheartDeck(c, catalog);
      final cards = catalog.where((card) => card.level == 1).toList();
      final higher = catalog.firstWhere((card) => card.level == 2);
      expect(deck.toggle(higher), isNotNull);
      expect(deck.toggle(cards.first), isNull);
      expect(deck.toggle(cards[1]), isNull);
      expect(deck.toggle(cards[2]), isNotNull);
      c.setText('DH_Level', '4');
      c.setCheckbox('DH_Tier2_DomainCard_1', SheetCheckboxValue.proficient);
      expect(deck.allowance, 6);
      for (final card in cards.skip(2).take(3)) {
        deck.toggle(card);
      }
      final incoming = catalog.firstWhere(
        (card) => card.level == 3 && card.recallCost == 2,
      );
      deck.toggle(incoming);
      expect(c.cardStateFor(incoming.id), DaggerheartCardState.vault);
      expect(deck.recall(incoming, free: false), isNotNull);
      c.setText('DH_Stress_Max', '1');
      expect(
        deck.recall(incoming, replace: cards.first, free: false),
        isNotNull,
      );
      expect(deck.active, contains(cards.first));
      expect(c.valueFor('DH_Stress_1'), isNull);
      c.setText('DH_Stress_Max', '2');
      expect(deck.recall(incoming, replace: cards.first, free: false), isNull);
      expect(c.valueFor('DH_Stress_2'), true);
      expect(deck.active, hasLength(5));
      expect(c.cardStateFor(cards.first.id), DaggerheartCardState.vault);
      expect(deck.recall(cards.first, replace: incoming, free: true), isNull);
      c.character.locked = true;
      expect(
        deck.recall(incoming, replace: cards.first, free: true),
        isNotNull,
      );
      expect(deck.active, contains(cards.first));
    },
  );
  testWidgets('Continuous sections hide without clearing character data', (
    tester,
  ) async {
    final c = _controller(dh: false);
    c.character.fields['AC'] = '17';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: VerticalSheetView(controller: c)),
      ),
    );
    final title = find.text('Combattimento');
    await tester.longPress(title);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('AC')), findsNothing);
    expect(c.valueFor('AC'), '17');
    await tester.longPress(title);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('AC')), findsOneWidget);
  });
  testWidgets(
    'Paged sections skip disabled titles and restore them on long press',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final c = _controller(dh: false);
      final hidden = <int>{};
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VerticalSheetView(
              controller: c,
              paged: true,
              hidden: hidden,
              speed: PageSpeed.fast,
            ),
          ),
        ),
      );
      final combat = find.text('Combattimento');
      await tester.tap(combat);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('AC')), findsOneWidget);
      await tester.longPress(combat);
      await tester.pumpAndSettle();
      expect(hidden, {1});
      expect(find.byKey(const ValueKey('AC')), findsNothing);
      await tester.drag(find.byType(PageView), const Offset(260, 0));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('CharacterName')), findsOneWidget);
      await tester.longPress(combat);
      await tester.pumpAndSettle();
      expect(hidden, isEmpty);
      await tester.tap(combat);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('AC')), findsOneWidget);
      await tester.ensureVisible(find.text('Incantesimi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Incantesimi'));
      await tester.pumpAndSettle();
      expect(find.text('SLOT TOTALI'), findsWidgets);
    },
  );
  testWidgets('Ranger Hope and paid recall work in the vertical pages UI', (
    tester,
  ) async {
    final catalog = (await tester.runAsync(DaggerheartCardDef.loadCatalog))!;
    final c = _controller();
    final card = catalog.firstWhere(
      (card) => card.level == 1 && card.recallCost == 1,
    );
    c.setCardState(card.id, DaggerheartCardState.vault);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DaggerheartVerticalSheetView(
            controller: c,
            paged: true,
            onManageCards: () {},
          ),
        ),
      ),
    );
    await tester.tap(find.text('Salute'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('HOPE'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Hold Them Off', findRichText: true),
      findsWidgets,
    );
    await tester.tap(find.text('Card'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('dh-vertical-card-${card.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Richiama dal Vault'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Richiama · 1 Stress'));
    await tester.pumpAndSettle();
    expect(c.valueFor('DH_Stress_1'), true);
    expect(c.cardStateFor(card.id), DaggerheartCardState.loadout);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DaggerheartCardsPage(controller: c)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Loadout 1/5'), findsOneWidget);
    await c.close();
  });
}
