import 'package:dnd_sheet_archive/controllers/daggerheart_deck.dart';
import 'package:dnd_sheet_archive/controllers/sheet_controller.dart';
import 'package:dnd_sheet_archive/data/character_repository.dart';
import 'package:dnd_sheet_archive/data/sheet_view_preferences.dart';
import 'package:dnd_sheet_archive/models/character.dart';
import 'package:dnd_sheet_archive/models/daggerheart_card.dart';
import 'package:dnd_sheet_archive/models/game_system.dart';
import 'package:dnd_sheet_archive/models/sheet_field.dart';
import 'package:dnd_sheet_archive/widgets/daggerheart_card_art.dart';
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
  test(
    'Vault includes slots revealed by an outlying Stress mark on the PDF',
    () {
      final c = _controller();
      final deck = DaggerheartDeck(c, const []);
      c.setCheckbox('DH_Stress_8', SheetCheckboxValue.proficient);
      expect(deck.freeStress, hasLength(7));
      expect(deck.freeStress.last, 'DH_Stress_7');
      c.setCheckbox('DH_Stress_8', SheetCheckboxValue.unchecked);
      expect(deck.freeStress, hasLength(6));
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
      await tester.ensureVisible(find.text('Abilità'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abilità'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(PageView), const Offset(-260, 0));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('Spellcasting Class 2')),
        findsOneWidget,
      );
      await tester.drag(find.byType(PageView), const Offset(-260, 0));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('Features and Traits')), findsOneWidget);
      await tester.ensureVisible(find.text('Incantesimi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Incantesimi'));
      await tester.pumpAndSettle();
      expect(find.text('SLOT TOTALI'), findsWidgets);
    },
  );
  testWidgets('Switching to instant keeps vertical pages still until release', (
    tester,
  ) async {
    final c = _controller(dh: false);
    Future<void> show(PageSpeed speed) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VerticalSheetView(controller: c, paged: true, speed: speed),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(PageSpeed.slow);
    final pager = find.byType(PageView);
    final pages = tester.widget<PageView>(pager).controller!;
    await tester.tap(find.text('Combattimento'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(pages.page, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    await show(PageSpeed.instant);
    expect(pages.page, 1);
    final swipe = await tester.startGesture(tester.getCenter(pager));
    await swipe.moveBy(const Offset(250, 0));
    await tester.pump(const Duration(milliseconds: 16));
    expect(pages.page, 1);
    await swipe.up();
    await tester.pump();
    expect(pages.page, 0);
    expect(pages.position.isScrollingNotifier.value, isFalse);
    await tester.tap(find.text('Combattimento'));
    await tester.pump();
    expect(pages.page, 1);
    expect(pages.position.isScrollingNotifier.value, isFalse);
  });
  testWidgets('Catalog clears domain filters and works with a short viewport', (
    tester,
  ) async {
    await tester.runAsync(DaggerheartCardDef.loadCatalog);
    final c = _controller();
    await tester.binding.setSurfaceSize(const Size(1000, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Future<void> show(bool compact) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DaggerheartCardsPage(controller: c, compactLayout: compact),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(false);
    await tester.tap(find.byKey(const ValueKey('dh-open-catalog-button')));
    await tester.pumpAndSettle();
    final domain = find.byKey(const ValueKey('dh-filter-domain-arcana'));
    await tester.tap(domain);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(domain).selected, isTrue);
    await tester.tap(find.text('Tutte'));
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(domain).selected, isFalse);
    await tester.binding.setSurfaceSize(const Size(320, 150));
    await show(true);
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(CustomScrollView).last).height,
      greaterThan(30),
    );
  });
  testWidgets('Card grid adapts to short and long text without empty rows', (
    tester,
  ) async {
    final catalog = (await tester.runAsync(DaggerheartCardDef.loadCatalog))!;
    final c = _controller();
    for (final card in catalog) {
      expect(card.bodyTop, inInclusiveRange(170, 360));
      expect(card.bodyBottom, inInclusiveRange(card.bodyTop + 1, 660));
    }
    for (final id in ['core_082', 'core_084', 'core_153']) {
      c.setCardState(id, DaggerheartCardState.loadout);
    }
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DaggerheartCardsPage(controller: c)),
      ),
    );
    await tester.pumpAndSettle();
    Rect tile(String id) => tester.getRect(find.byKey(ValueKey('dh-card-$id')));
    expect(tile('core_084').height, lessThan(tile('core_082').height));
    expect(tile('core_153').top, closeTo(tile('core_084').bottom + 6, .1));
    expect(find.byType(DaggerheartCardArt), findsNWidgets(3));
    await c.close();
  });
  testWidgets('Vertical sheets and selected cards stack cards on phones', (
    tester,
  ) async {
    await tester.runAsync(DaggerheartCardDef.loadCatalog);
    final c = _controller();
    for (final id in ['core_082', 'core_084']) {
      c.setCardState(id, DaggerheartCardState.loadout);
    }
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    void checkColumn(String prefix) {
      Rect tile(String id) =>
          tester.getRect(find.byKey(ValueKey('$prefix-$id')));
      final first = tile('core_082');
      final second = tile('core_084');
      expect(first.width, greaterThan(300));
      expect(second.left, first.left);
      expect(second.top, closeTo(first.bottom + 6, .1));
    }

    for (final paged in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DaggerheartVerticalSheetView(
              key: ValueKey(paged),
              controller: c,
              paged: paged,
              onManageCards: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Card'));
      await tester.pumpAndSettle();
      checkColumn('dh-vertical-card');
    }
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DaggerheartCardsPage(controller: c, singleColumn: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    checkColumn('dh-card');
    await c.close();
  });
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
    await tester.tap(find.text('Salute e Tratti'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('HOPE'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Hold Them Off', findRichText: true),
      findsWidgets,
    );
    expect(find.byKey(const ValueKey('dh-add-experience')), findsOneWidget);
    expect(find.byKey(const ValueKey('dh-gold-handful-inc')), findsNothing);
    await tester.drag(find.byType(PageView), const Offset(-350, 0));
    await tester.pumpAndSettle();
    final tile = find.byKey(ValueKey('dh-vertical-card-${card.id}'));
    final size = tester.getSize(tile);
    expect(size.height, lessThan(size.width * 1.25));
    await tester.tap(tile);
    await tester.pumpAndSettle();
    final dialog = find.byType(InteractiveViewer);
    final compactHeight = tester.getSize(dialog).height;
    await tester.tap(find.byTooltip('Carta originale'));
    await tester.pumpAndSettle();
    expect(tester.getSize(dialog).height, greaterThan(compactHeight));
    await tester.tap(find.byTooltip('Vista compatta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Richiama dal Vault'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Richiama · 1 Stress'));
    await tester.pumpAndSettle();
    expect(c.valueFor('DH_Stress_1'), true);
    expect(c.cardStateFor(card.id), DaggerheartCardState.loadout);
    await tester.tap(find.text('Equip e Zaino'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('dh-add-secondary-weapon')),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('dh-gold-handful-inc'))).dy,
      lessThan(
        tester
            .getTopLeft(find.byKey(const ValueKey('DH_Inventory_Multiline')))
            .dy,
      ),
    );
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
