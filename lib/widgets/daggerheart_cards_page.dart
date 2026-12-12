import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import '../controllers/sheet_controller.dart';
import '../controllers/daggerheart_deck.dart';
import '../models/daggerheart_card.dart';
import '../models/game_system.dart';
import '../theme/sheet_palette.dart';
import 'daggerheart_card_art.dart';

void _report(BuildContext context, String? message) {
  if (message == null) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<void> _recall(
  BuildContext context,
  DaggerheartDeck deck,
  DaggerheartCardDef card,
) async {
  DaggerheartCardDef? outgoing;
  final active = deck.active;
  final full = active.length >= DaggerheartDeck.capacity;
  final cost = card.recallCost;
  final available = deck.freeStress.length;
  final free = await showDialog<bool>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, refresh) {
        final ready = !full || outgoing != null;
        return AlertDialog(
          title: Text('Richiama ${card.title}'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Costo di richiamo · $cost Stress ($available disponibili)'),
              if (full) ...[
                const SizedBox(height: 12),
                const Text('Sposta nel Vault'),
                DropdownButton<DaggerheartCardDef>(
                  isExpanded: true,
                  hint: const Text('Scegli dal Loadout'),
                  value: outgoing,
                  items: [
                    for (final c in active)
                      DropdownMenuItem(
                        value: c,
                        child: Text(c.title, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (c) => refresh(() => outgoing = c),
                ),
              ],
              if (cost > available)
                const Text('Stress insufficiente per il richiamo.'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Annulla'),
            ),
            if (cost > 0)
              TextButton(
                onPressed: ready ? () => Navigator.pop(dialog, true) : null,
                child: const Text('Riposo o nuova carta · gratis'),
              ),
            FilledButton(
              onPressed: ready && available >= cost
                  ? () => Navigator.pop(dialog, false)
                  : null,
              child: Text('Richiama · $cost Stress'),
            ),
          ],
        );
      },
    ),
  );
  if (free == null || !context.mounted) return;
  final error = deck.recall(card, replace: outgoing, free: free);
  if (error == null) {
    Navigator.pop(context);
  } else {
    _report(context, error);
  }
}

/// Mostra il dialog di anteprima ingrandibile (pinch/scroll zoom) di una card
/// Daggerheart con azioni rapide per Loadout/Vault e selezione/rimozione.
Future<void> showDaggerheartCardPreviewDialog({
  required BuildContext context,
  required SheetController controller,
  required DaggerheartCardDef card,
}) {
  bool original = false;
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, refresh) => ListenableBuilder(
        listenable: Listenable.merge([controller, controller.lockedState]),
        builder: (context, _) {
          final locked = controller.locked;
          final deck = DaggerheartDeck(
            controller,
            DaggerheartCardDef.cachedCatalog ?? [card],
          );
          final state = controller.cardStateFor(card.id);
          final isDomain = card.category == DaggerheartCardCategory.domain;
          return Dialog(
            key: const ValueKey('dh-card-preview-dialog'),
            insetPadding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460, maxHeight: 740),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                card.title,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                isDomain
                                    ? '${card.subtitle} · Richiamo ${card.recallCost} Stress'
                                    : card.subtitle,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: original
                              ? 'Vista compatta'
                              : 'Carta originale',
                          icon: Icon(original ? Icons.compress : Icons.expand),
                          onPressed: () => refresh(() => original = !original),
                        ),
                        IconButton(
                          tooltip: 'Chiudi',
                          onPressed: () => Navigator.pop(dialogContext),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Flexible(
                      child: Align(
                        heightFactor: 1,
                        child: AspectRatio(
                          aspectRatio: original
                              ? 5 / 7
                              : card.compactAspectRatio,
                          child: InteractiveViewer(
                            key: ValueKey(original),
                            minScale: 1,
                            maxScale: 3.5,
                            child: original
                                ? Image.asset(card.asset, fit: BoxFit.contain)
                                : DaggerheartCardArt(card: card),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (isDomain && state.isSelected)
                          OutlinedButton.icon(
                            onPressed: locked
                                ? null
                                : () {
                                    if (state == DaggerheartCardState.vault) {
                                      _recall(context, deck, card);
                                    } else {
                                      controller.setCardState(
                                        card.id,
                                        DaggerheartCardState.vault,
                                      );
                                    }
                                  },
                            icon: Icon(
                              state == DaggerheartCardState.vault
                                  ? Icons.bolt_outlined
                                  : Icons.inventory_2_outlined,
                            ),
                            label: Text(
                              state == DaggerheartCardState.vault
                                  ? 'Richiama dal Vault'
                                  : 'Sposta in Vault',
                            ),
                          ),
                        FilledButton.icon(
                          onPressed: locked
                              ? null
                              : () {
                                  final message = deck.toggle(card);
                                  Navigator.pop(dialogContext);
                                  _report(context, message);
                                },
                          icon: Icon(
                            state.isSelected
                                ? Icons.remove_circle_outline
                                : Icons.add_circle_outline,
                          ),
                          label: Text(
                            state.isSelected ? 'Rimuovi' : 'Seleziona card',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

enum _CardsViewTab { selected, catalog }

/// Pagina dedicata alle card di Daggerheart: mostra le card selezionate per il
/// personaggio e permette di sceglierle dal catalogo filtrabile e ricercabile.
class DaggerheartCardsPage extends StatefulWidget {
  const DaggerheartCardsPage({
    super.key,
    required this.controller,
    this.compactLayout = false,
    this.singleColumn = false,
  });

  final SheetController controller;
  final bool compactLayout;
  final bool singleColumn;

  @override
  State<DaggerheartCardsPage> createState() => _DaggerheartCardsPageState();
}

class _DaggerheartCardsPageState extends State<DaggerheartCardsPage> {
  List<DaggerheartCardDef>? _catalog;
  Object? _catalogError;
  _CardsViewTab _tab = _CardsViewTab.selected;
  final _searchController = TextEditingController();
  String _query = '';
  DaggerheartCardCategory? _categoryFilter;
  String? _domainFilter;
  int? _levelFilter;
  bool _onlyClassRelevant = false;
  bool _levelOnly = true;
  DaggerheartDeck get _deck => DaggerheartDeck(widget.controller, _catalog!);

  DaggerheartClass? get _characterClass =>
      widget.controller.character.daggerheartClass;

  bool get _hasSpecificClass =>
      _characterClass != null && _characterClass != DaggerheartClass.blank;

  @override
  void initState() {
    super.initState();
    _catalog = DaggerheartCardDef.cachedCatalog;
    if (_catalog == null) {
      unawaited(
        DaggerheartCardDef.loadCatalog().then(
          (cards) {
            if (!mounted) return;
            setState(() => _catalog = cards);
          },
          onError: (Object error) {
            if (!mounted) return;
            setState(() => _catalogError = error);
          },
        ),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<DaggerheartCardDef> _filteredCatalog(
    List<DaggerheartCardDef> all,
    int level,
  ) {
    final normalized = _query.trim().toLowerCase();
    final cls = _characterClass;
    return [
      for (final card in all)
        if (_matchesFilters(card, normalized, cls, level)) card,
    ];
  }

  bool _matchesFilters(
    DaggerheartCardDef card,
    String normalizedQuery,
    DaggerheartClass? cls,
    int level,
  ) {
    if (_levelOnly && (card.level ?? 1) > level) return false;
    if (_categoryFilter != null && card.category != _categoryFilter) {
      return false;
    }
    if (_onlyClassRelevant && cls != null && cls != DaggerheartClass.blank) {
      if (card.category == DaggerheartCardCategory.subclass &&
          card.className != cls.id) {
        return false;
      }
      if (card.category == DaggerheartCardCategory.domain &&
          !cls.domains.contains(card.domain)) {
        return false;
      }
    }
    if (_domainFilter != null) {
      if (card.category != DaggerheartCardCategory.domain ||
          card.domain != _domainFilter) {
        return false;
      }
    }
    if (_levelFilter != null) {
      if (card.category != DaggerheartCardCategory.domain ||
          card.level != _levelFilter) {
        return false;
      }
    }
    return card.matchesQuery(normalizedQuery);
  }

  Future<void> _showCardPreview(DaggerheartCardDef card) =>
      showDaggerheartCardPreviewDialog(
        context: context,
        controller: widget.controller,
        card: card,
      );

  @override
  Widget build(BuildContext context) {
    final palette = SheetPalette.of(context);
    final catalog = _catalog;
    final error = _catalogError;
    return ColoredBox(
      color: palette.paper,
      child: Column(
        children: [
          // Spazio riservato ai controlli fluttuanti in alto di SheetScreen.
          const SizedBox(height: 42),
          Expanded(
            child: error != null
                ? Center(
                    child: Card(
                      margin: const EdgeInsets.all(24),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'Impossibile caricare il catalogo delle card.\n$error',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  )
                : catalog == null
                ? const Center(child: CircularProgressIndicator())
                : ListenableBuilder(
                    listenable: Listenable.merge([
                      widget.controller,
                      widget.controller.lockedState,
                    ]),
                    builder: (context, _) => _buildContent(context, catalog),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, List<DaggerheartCardDef> catalog) {
    final deck = _deck;
    final level = deck.level;
    final selectedMap = widget.controller.selectedCards;
    final locked = widget.controller.locked;
    final palette = SheetPalette.of(context);

    final selectedCards = <DaggerheartCardDef>[];
    var active = 0;
    var domains = 0;
    for (final card in catalog) {
      final state = selectedMap[card.id];
      if (state == null) continue;
      selectedCards.add(card);
      if (card.category == DaggerheartCardCategory.domain) {
        domains++;
        if (state == DaggerheartCardState.loadout) active++;
      }
    }

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: widget.singleColumn && _tab == _CardsViewTab.selected
              ? 600
              : 1080,
        ),
        child: LayoutBuilder(
          builder: (context, bounds) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: bounds.maxHeight * .55),
                child: SingleChildScrollView(
                  primary: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            SegmentedButton<_CardsViewTab>(
                              key: const ValueKey('dh-cards-tab-switcher'),
                              segments: [
                                ButtonSegment<_CardsViewTab>(
                                  value: _CardsViewTab.selected,
                                  icon: const Icon(Icons.style),
                                  label: Text(
                                    'Le mie card (${selectedCards.length})',
                                  ),
                                ),
                                ButtonSegment<_CardsViewTab>(
                                  value: _CardsViewTab.catalog,
                                  icon: const Icon(Icons.library_add_outlined),
                                  label: Text('Catalogo (${catalog.length})'),
                                ),
                              ],
                              selected: {_tab},
                              onSelectionChanged: (selection) {
                                setState(() => _tab = selection.first);
                              },
                            ),
                            if (locked && !widget.compactLayout)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.lock_outline,
                                    size: 16,
                                    color: palette.ink.withValues(alpha: .7),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Scheda bloccata',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          color: palette.ink.withValues(
                                            alpha: .7,
                                          ),
                                        ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 2,
                        ),
                        child: Text(
                          'Lv $level · Dominio $domains/${deck.allowance} · Loadout $active/${DaggerheartDeck.capacity} · Vault ${domains - active}',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                      if (_tab == _CardsViewTab.catalog)
                        _buildFilterBar(context, level),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _tab == _CardsViewTab.selected
                    ? _buildSelectedView(
                        context,
                        selectedCards,
                        selectedMap,
                        locked,
                      )
                    : _buildCatalogGrid(
                        context,
                        _filteredCatalog(catalog, level),
                        selectedMap,
                        locked,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterBar(BuildContext context, int level) {
    final cls = _characterClass;
    final showDomainControls =
        _categoryFilter == null ||
        _categoryFilter == DaggerheartCardCategory.domain;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('dh-cards-search'),
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Cerca card per nome, dominio, classe o testo…',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              border: const OutlineInputBorder(),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Pulisci ricerca',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterChip(
                label: Text('Fino a Lv $level'),
                selected: _levelOnly,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onSelected: (v) => setState(() {
                  _levelOnly = v;
                  if (v) _levelFilter = null;
                }),
              ),
              if (_hasSpecificClass && cls != null)
                FilterChip(
                  key: const ValueKey('dh-filter-class'),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  label: Text(
                    'Solo ${cls.label} (${cls.domains.map((d) => daggerheartDomainLabels[d] ?? d).join(' & ')})',
                  ),
                  selected: _onlyClassRelevant,
                  onSelected: (value) => setState(() {
                    _onlyClassRelevant = value;
                    if (value &&
                        _domainFilter != null &&
                        !cls.domains.contains(_domainFilter)) {
                      _domainFilter = null;
                    }
                  }),
                ),
              ChoiceChip(
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                label: const Text('Tutte'),
                selected: _categoryFilter == null,
                onSelected: (_) => setState(() {
                  _categoryFilter = null;
                  _domainFilter = null;
                  _levelFilter = null;
                }),
              ),
              for (final category in DaggerheartCardCategory.values)
                ChoiceChip(
                  key: ValueKey('dh-filter-cat-${category.id}'),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  label: Text(category.label),
                  selected: _categoryFilter == category,
                  onSelected: (_) => setState(() {
                    _categoryFilter = category;
                    if (category != DaggerheartCardCategory.domain) {
                      _domainFilter = null;
                      _levelFilter = null;
                    }
                  }),
                ),
            ],
          ),
          if (showDomainControls) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  label: const Text('Tutti i domini'),
                  selected: _domainFilter == null,
                  onSelected: (_) => setState(() => _domainFilter = null),
                ),
                for (final entry in daggerheartDomainLabels.entries)
                  if (!_onlyClassRelevant ||
                      !_hasSpecificClass ||
                      (cls?.domains.contains(entry.key) ?? true))
                    ChoiceChip(
                      key: ValueKey('dh-filter-domain-${entry.key}'),
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      label: Text(entry.value),
                      selected: _domainFilter == entry.key,
                      onSelected: (_) => setState(() {
                        _domainFilter = _domainFilter == entry.key
                            ? null
                            : entry.key;
                        if (_domainFilter != null) {
                          _categoryFilter = DaggerheartCardCategory.domain;
                        }
                      }),
                    ),
                DropdownButton<int?>(
                  key: const ValueKey('dh-filter-level'),
                  value: _levelFilter,
                  isDense: true,
                  underline: const SizedBox.shrink(),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Tutti i livelli'),
                    ),
                    for (var lv = 1; lv <= 10; lv++)
                      DropdownMenuItem<int?>(
                        value: lv,
                        child: Text('Livello $lv'),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    _levelFilter = value;
                    if (value != null && value > level) {
                      _levelOnly = false;
                    }
                    if (value != null) {
                      _categoryFilter = DaggerheartCardCategory.domain;
                    }
                  }),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSelectedView(
    BuildContext context,
    List<DaggerheartCardDef> selectedCards,
    Map<String, DaggerheartCardState> selectedMap,
    bool locked,
  ) {
    final palette = SheetPalette.of(context);
    if (selectedCards.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.style_outlined,
                size: 56,
                color: palette.ink.withValues(alpha: .45),
              ),
              const SizedBox(height: 12),
              Text(
                'Nessuna card selezionata',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: palette.ink),
              ),
              const SizedBox(height: 6),
              Text(
                'Seleziona Ancestry, Community, Subclass e carte Domain '
                'dal catalogo Daggerheart.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: palette.ink.withValues(alpha: .72),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const ValueKey('dh-open-catalog-button'),
                onPressed: () => setState(() => _tab = _CardsViewTab.catalog),
                icon: const Icon(Icons.library_add_outlined),
                label: Text(locked ? 'Sfoglia catalogo' : 'Seleziona card'),
              ),
            ],
          ),
        ),
      );
    }

    final identityCards = <DaggerheartCardDef>[];
    final loadoutDomainCards = <DaggerheartCardDef>[];
    final vaultDomainCards = <DaggerheartCardDef>[];
    for (final card in selectedCards) {
      if (card.category != DaggerheartCardCategory.domain) {
        identityCards.add(card);
      } else if (selectedMap[card.id] == DaggerheartCardState.vault) {
        vaultDomainCards.add(card);
      } else {
        loadoutDomainCards.add(card);
      }
    }

    return CustomScrollView(
      slivers: [
        if (identityCards.isNotEmpty) ...[
          _sectionHeader(
            context,
            'Ancestry, Community & Subclass (${identityCards.length})',
          ),
          _cardSliver(identityCards, selectedMap, locked, catalogMode: false),
        ],
        if (loadoutDomainCards.isNotEmpty) ...[
          _sectionHeader(
            context,
            'Domain · Loadout (${loadoutDomainCards.length})',
          ),
          _cardSliver(
            loadoutDomainCards,
            selectedMap,
            locked,
            catalogMode: false,
          ),
        ],
        if (vaultDomainCards.isNotEmpty) ...[
          _sectionHeader(
            context,
            'Domain · Vault (${vaultDomainCards.length})',
          ),
          _cardSliver(
            vaultDomainCards,
            selectedMap,
            locked,
            catalogMode: false,
          ),
        ],
        SliverPadding(
          padding: EdgeInsets.only(bottom: widget.compactLayout ? 16 : 92),
        ),
      ],
    );
  }

  Widget _buildCatalogGrid(
    BuildContext context,
    List<DaggerheartCardDef> cards,
    Map<String, DaggerheartCardState> selectedMap,
    bool locked,
  ) {
    if (cards.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Nessuna card corrisponde ai filtri selezionati.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: SheetPalette.of(context).ink.withValues(alpha: .72),
            ),
          ),
        ),
      );
    }
    return CustomScrollView(
      slivers: [
        _cardSliver(cards, selectedMap, locked, catalogMode: true),
        SliverPadding(
          padding: EdgeInsets.only(bottom: widget.compactLayout ? 16 : 92),
        ),
      ],
    );
  }

  SliverPadding _sectionHeader(BuildContext context, String title) =>
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
        sliver: SliverToBoxAdapter(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontFamily: 'RobotoSlab',
              fontWeight: FontWeight.w700,
              color: SheetPalette.of(context).ink,
            ),
          ),
        ),
      );

  SliverPadding _cardSliver(
    List<DaggerheartCardDef> cards,
    Map<String, DaggerheartCardState> selectedMap,
    bool locked, {
    required bool catalogMode,
  }) {
    Widget buildCard(BuildContext context, int index) {
      final card = cards[index];
      final state = selectedMap[card.id] ?? DaggerheartCardState.none;
      return _CardTile(
        key: ValueKey('dh-card-${card.id}'),
        card: card,
        state: state,
        locked: locked,
        catalogMode: catalogMode,
        onTap: () {
          if (catalogMode && !locked) {
            _report(context, _deck.toggle(card));
          } else {
            unawaited(_showCardPreview(card));
          }
        },
        onZoom: () => unawaited(_showCardPreview(card)),
        onRemove: locked
            ? null
            : () => widget.controller.setCardState(
                card.id,
                DaggerheartCardState.none,
              ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      sliver: widget.singleColumn && !catalogMode
          ? SliverList.separated(
              itemCount: cards.length,
              itemBuilder: buildCard,
              separatorBuilder: (_, _) => const SizedBox(height: 6),
            )
          : SliverMasonryGrid.extent(
              maxCrossAxisExtent: 210,
              mainAxisSpacing: 6,
              crossAxisSpacing: 8,
              childCount: cards.length,
              itemBuilder: buildCard,
            ),
    );
  }
}

class _CardTile extends StatelessWidget {
  const _CardTile({
    super.key,
    required this.card,
    required this.state,
    required this.locked,
    required this.catalogMode,
    required this.onTap,
    required this.onZoom,
    this.onRemove,
  });

  final DaggerheartCardDef card;
  final DaggerheartCardState state;
  final bool locked;
  final bool catalogMode;
  final VoidCallback onTap;
  final VoidCallback onZoom;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = state.isSelected;
    final borderColor = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.outlineVariant;
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor, width: selected ? 2.4 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DaggerheartCardArt(card: card, cacheWidth: 400),
            Row(
              children: [
                IconButton(
                  tooltip: 'Ingrandisci',
                  onPressed: onZoom,
                  icon: const Icon(Icons.zoom_in, size: 18),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 30,
                    height: 34,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        card.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        card.compactSubtitle,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (state == DaggerheartCardState.vault)
                        Text(
                          'Vault',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ),
                if (catalogMode && selected)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(
                      Icons.check_circle,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                  )
                else if (!catalogMode && !locked && onRemove != null)
                  IconButton(
                    tooltip: 'Rimuovi',
                    onPressed: onRemove,
                    icon: const Icon(Icons.close, size: 16),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 28,
                      height: 34,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
