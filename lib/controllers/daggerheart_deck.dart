import '../models/daggerheart_card.dart';
import '../models/sheet_field.dart';
import 'sheet_controller.dart';

/// Le scelte già salvate restano accessibili anche dopo una riduzione di livello.
class DaggerheartDeck {
  DaggerheartDeck(this.controller, this.catalog);
  final SheetController controller;
  final List<DaggerheartCardDef> catalog;
  static const capacity = 5;
  int get level =>
      (int.tryParse(controller.valueFor('DH_Level')?.toString().trim() ?? '') ??
              1)
          .clamp(1, 10);
  bool _checked(String key) =>
      SheetCheckboxValue.fromStored(controller.valueFor(key)) !=
      SheetCheckboxValue.unchecked;
  int get allowance {
    var total = level + 1;
    for (var tier = 2; tier <= 4; tier++) {
      if (level >= tier * 3 - 4 && _checked('DH_Tier${tier}_DomainCard_1')) {
        total++;
      }
    }
    return total;
  }

  List<DaggerheartCardDef> get domains => [
    for (final card in catalog)
      if (card.category == DaggerheartCardCategory.domain &&
          controller.cardStateFor(card.id).isSelected)
        card,
  ];
  List<DaggerheartCardDef> get active => domains
      .where(
        (card) =>
            controller.cardStateFor(card.id) == DaggerheartCardState.loadout,
      )
      .toList();
  List<String> get freeStress {
    final max =
        (int.tryParse(controller.valueFor('DH_Stress_Max')?.toString() ?? '') ??
                6)
            .clamp(1, 12);
    return [
      for (var i = 1; i <= max; i++)
        if (!_checked('DH_Stress_$i')) 'DH_Stress_$i',
    ];
  }

  String? toggle(DaggerheartCardDef card) {
    if (controller.locked) return 'Scheda bloccata';
    if (controller.cardStateFor(card.id).isSelected ||
        card.category != DaggerheartCardCategory.domain) {
      controller.toggleCard(card.id);
      return null;
    }
    if ((card.level ?? 1) > level) return 'Serve il livello ${card.level}.';
    if (domains.length >= allowance) {
      return 'Hai già $allowance carte Dominio. Rimuovine una per sostituirla.';
    }
    final full = active.length >= capacity;
    controller.setCardState(
      card.id,
      full ? DaggerheartCardState.vault : DaggerheartCardState.loadout,
    );
    return full ? '${card.title} aggiunta al Vault.' : null;
  }

  String? recall(
    DaggerheartCardDef card, {
    DaggerheartCardDef? replace,
    required bool free,
  }) {
    if (controller.locked ||
        card.category != DaggerheartCardCategory.domain ||
        controller.cardStateFor(card.id) != DaggerheartCardState.vault) {
      return 'Carta non disponibile.';
    }
    if ((card.level ?? 1) > level) return 'Serve il livello ${card.level}.';
    final current = active;
    if (current.length > capacity) {
      return 'Sposta prima le carte in eccesso nel Vault.';
    }
    if (current.length == capacity && !current.contains(replace)) {
      return 'Scegli una carta da spostare nel Vault.';
    }
    final cost = free ? 0 : card.recallCost;
    final slots = freeStress;
    if (cost > slots.length) return 'Stress disponibile insufficiente.';
    for (final slot in slots.take(cost)) {
      controller.setCheckbox(slot, SheetCheckboxValue.proficient);
    }
    if (current.length == capacity) {
      controller.setCardState(replace!.id, DaggerheartCardState.vault);
    }
    controller.setCardState(card.id, DaggerheartCardState.loadout);
    return null;
  }
}
