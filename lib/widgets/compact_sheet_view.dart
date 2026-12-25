import 'package:flutter/material.dart';

import '../controllers/sheet_controller.dart';
import '../data/sheet_view_preferences.dart';
import '../models/sheet_field.dart';
import '../models/vertical_sheet_schema.dart';
import '../theme/sheet_palette.dart';
import 'comment_dialog.dart';
import 'compact_sheet_icon.dart';
import 'dice_roller_overlay.dart';
import 'inline_markdown.dart';
import 'sheet_pager.dart';
import 'vertical_sheet_view.dart' show FramedImageField;

/// Scheda D&D in nove sezioni con indice e lanciadadi nella barra inferiore.
class CompactSheetView extends StatefulWidget {
  const CompactSheetView({
    super.key,
    required this.controller,
    required this.speed,
  });
  final SheetController controller;
  final PageSpeed speed;

  @override
  State<CompactSheetView> createState() => _CompactSheetViewState();
}

enum _Section {
  character('Personaggio', CompactSheetIcon.crest),
  skills('Abilità', CompactSheetIcon.skills),
  attacks('Attacchi', CompactSheetIcon.sword),
  magic('Magia', CompactSheetIcon.book),
  inventory('Inventario', CompactSheetIcon.bag),
  features('Privilegi', CompactSheetIcon.star),
  identity('Identità', CompactSheetIcon.person),
  personality('Personalità', CompactSheetIcon.mask),
  story('Storia', CompactSheetIcon.map);

  const _Section(this.label, this.icon);
  final String label;
  final CompactSheetIcon icon;
}

class _CompactSheetViewState extends State<CompactSheetView> {
  final _pages = PageController(keepPage: false);
  _Section _section = _Section.character;
  bool _indexOpen = false;
  int _level = 0;
  SheetController get _sheet => widget.controller;
  SheetPalette get _palette => SheetPalette.of(context);
  Color get _ink => _palette.ink;
  Color get _paper =>
      _palette.paper == Colors.white ? const Color(0xfffaf9f2) : _palette.paper;
  static const _scroll = BorderRadius.only(
    topLeft: Radius.circular(15),
    bottomRight: Radius.circular(15),
    topRight: Radius.circular(3),
    bottomLeft: Radius.circular(3),
  );

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  String _value(String key) => _sheet.character.nameFields.contains(key)
      ? _sheet.character.name
      : _sheet.valueFor(key)?.toString() ?? '';

  bool _known(VerticalSpellLevelDef level) =>
      [
        level.slotsTotalField,
        level.slotsExpendedField,
      ].any((k) => k != null && (int.tryParse(_value(k)) ?? 0) > 0) ||
      level.spells.any(_written);

  bool _ready(VerticalSpellSlotDef spell) =>
      spell.preparedCheckbox != null &&
      _sheet.valueFor(spell.preparedCheckbox!) == true;
  bool _written(VerticalSpellSlotDef spell) =>
      _value(spell.nameField).isNotEmpty || _ready(spell);

  void _step(int direction) {
    if (_indexOpen) {
      setState(() => _indexOpen = false);
      return;
    }
    if (_section == _Section.magic) {
      for (
        var n = _level + direction;
        n >= 0 && n < verticalSpellLevels.length;
        n += direction
      ) {
        if (n == 0 || _known(verticalSpellLevels[n])) {
          setState(() => _level = n);
          return;
        }
      }
    }
    final next = (_section.index + direction) % _Section.values.length;
    if ((next - _section.index).abs() > 1) {
      _pages.jumpToPage(next);
    } else {
      widget.speed.go(_pages, next);
    }
  }

  void _onPageChanged(int index) {
    setState(() {
      if (index == _Section.magic.index) {
        _level = _section == _Section.inventory
            ? verticalSpellLevels
                  .lastWhere(_known, orElse: () => verticalSpellLevels.first)
                  .level
            : 0;
      }
      _section = _Section.values[index];
    });
  }

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 510),
      child: Material(
        color: _paper,
        child: IconTheme(
          data: IconThemeData(color: _ink),
          child: Padding(
            padding: const EdgeInsets.only(top: 44),
            child: LayoutBuilder(
              builder: (context, bounds) {
                final bar = bounds.maxHeight >= 120;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(bottom: bar ? 52 : 0),
                      child: ListenableBuilder(
                        listenable: Listenable.merge([
                          _sheet,
                          _sheet.lockedState,
                        ]),
                        builder: (context, _) => Stack(
                          fit: StackFit.expand,
                          children: [
                            Offstage(
                              offstage: _indexOpen,
                              child: SheetPager(
                                controller: _pages,
                                speed: widget.speed,
                                itemCount: _Section.values.length,
                                onPageChanged: _onPageChanged,
                                itemBuilder: (_, i) =>
                                    _page(_Section.values[i]),
                              ),
                            ),
                            if (_indexOpen) _index(),
                          ],
                        ),
                      ),
                    ),
                    if (bar) ...[
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 50,
                        child: _rule(),
                      ),
                      DiceRollerOverlay(
                        rollLifetime: const Duration(seconds: 20),
                        navigationBuilder: _navigation,
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );

  Widget _navigation(VoidCallback openDice) => Row(
    children: [
      Expanded(
        child: IconButton(
          tooltip: 'Precedente',
          onPressed: () => _step(-1),
          icon: const Icon(Icons.chevron_left, size: 32),
        ),
      ),
      Expanded(
        flex: 2,
        child: Tooltip(
          message: _indexOpen ? 'Chiudi indice' : 'Indice',
          child: InkWell(
            onTap: () => setState(() => _indexOpen = !_indexOpen),
            child: SizedBox(
              height: 48,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_indexOpen ? Icons.close : Icons.menu, size: 23),
                  const SizedBox(width: 6),
                  Flexible(
                    child: _title(_indexOpen ? 'Indice' : _section.label, 16),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      Expanded(
        child: IconButton(
          tooltip: 'Apri lanciadadi',
          onPressed: openDice,
          icon: CompactSheetIcon.d20.draw(_ink, size: 30),
        ),
      ),
      Expanded(
        child: IconButton(
          tooltip: 'Successiva',
          onPressed: () => _step(1),
          icon: const Icon(Icons.chevron_right, size: 32),
        ),
      ),
    ],
  );

  Widget _index() => LayoutBuilder(
    builder: (_, bounds) {
      final h = ((bounds.maxHeight - 64) / 5).clamp(72.0, 126.0);
      Widget entry(_Section s) {
        final selected = _section == s;
        final color = selected ? _paper : _ink;
        return Semantics(
          selected: selected,
          button: true,
          child: InkWell(
            onTap: () {
              setState(() => _indexOpen = false);
              _pages.jumpToPage(s.index);
            },
            child: Container(
              height: h,
              decoration: BoxDecoration(
                color: selected ? _ink : null,
                borderRadius: _scroll,
                border: Border.all(color: _ink),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  s.icon.draw(color, size: h * .39),
                  const SizedBox(height: 4),
                  _title(s.label, 18, color: color),
                ],
              ),
            ),
          ),
        );
      }

      return SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            entry(_Section.character),
            for (var i = 1; i < _Section.values.length; i += 2)
              _row([
                entry(_Section.values[i]),
                entry(_Section.values[i + 1]),
              ], gap: 10),
          ],
        ),
      );
    },
  );

  Widget _page(_Section section) => LayoutBuilder(
    builder: (context, bounds) {
      final height = (bounds.maxHeight - 20).clamp(0.0, 900.0);
      final items = switch (section) {
        _Section.character => _home(height),
        _Section.skills => [_skills()],
        _Section.attacks => [
          for (final (i, attack) in verticalAttacks.indexed)
            _attack(attack, i + 1),
          _note(
            'AttacksSpellcasting',
            'Note su attacchi e incantesimi',
            CompactSheetIcon.sword,
            (height - 344).clamp(155, 480),
          ),
        ],
        _Section.magic => _magic(verticalSpellLevels[_level]),
        _Section.inventory => [
          _note(
            'Equipment',
            'Equipaggiamento',
            CompactSheetIcon.bag,
            height * .55,
          ),
          _frame(
            Column(
              children: [
                _note(
                  'Treasure',
                  'Tesoro',
                  CompactSheetIcon.star,
                  (height * .45 - 74).clamp(126, 350),
                  framed: false,
                ),
                _rule(),
                _strip([
                  for (final coin in verticalCoins)
                    _field(coin.field, coin.label, size: 18),
                ]),
              ],
            ),
          ),
        ],
        _Section.features => [
          _note(
            'Features and Traits',
            'Privilegi e tratti',
            CompactSheetIcon.star,
            height * .32,
          ),
          _note(
            'Feat+Traits',
            'Altri privilegi e tratti',
            CompactSheetIcon.crest,
            height * .32,
          ),
          _note(
            'ProficienciesLang',
            'Competenze e linguaggi',
            CompactSheetIcon.book,
            height * .32,
          ),
        ],
        _Section.identity => [
          _crest(),
          ..._pairs(verticalIdentityFields),
          _field('Spellcasting Class 2', 'Classe da incantatore'),
          FramedImageField(
            fieldName: 'CharacterAppearanceImage',
            label: 'Ritratto',
            boxSize: const Size(172, 222),
            maxHeight: 206,
            controller: _sheet,
          ),
          ..._pairs(verticalAppearanceFields),
        ],
        _Section.personality => [
          for (final (i, f) in verticalPersonalityFields.indexed)
            _note(
              f.field,
              f.label,
              const [
                CompactSheetIcon.person,
                CompactSheetIcon.star,
                CompactSheetIcon.heart,
                CompactSheetIcon.mask,
              ][i],
              height * .235,
            ),
        ],
        _Section.story => [
          _field('CharacterName 2', 'Nome sulla seconda pagina'),
          _note('Backstory', 'Storia', CompactSheetIcon.map, height * .32),
          _field('FactionName', 'Fazione'),
          FramedImageField(
            fieldName: 'FactionSymbolImage',
            label: 'Simbolo',
            boxSize: const Size(143, 114),
            maxHeight: 128,
            controller: _sheet,
          ),
          _note(
            'Allies',
            'Alleati e organizzazioni',
            CompactSheetIcon.person,
            height * .22,
          ),
        ],
      };
      return SingleChildScrollView(
        key: PageStorageKey(
          'compact-${section.name}-${section == _Section.magic ? _level : 0}',
        ),
        primary: false,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: section == _Section.magic
                ? MainAxisAlignment.start
                : MainAxisAlignment.spaceBetween,
            spacing: section == _Section.character ? 6 : 10,
            children: items,
          ),
        ),
      );
    },
  );

  Future<void> _edit(String key, String label, bool multiline) async {
    final initial = _value(key);
    final locked = _sheet.locked;
    var value = initial;
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(label),
        scrollable: true,
        content: SizedBox(
          width: 420,
          child: TextFormField(
            initialValue: initial,
            readOnly: locked,
            autofocus: !locked,
            minLines: multiline ? 5 : 1,
            maxLines: multiline ? null : 1,
            onChanged: (text) => value = text,
            onFieldSubmitted: !locked && !multiline
                ? (text) => Navigator.pop(context, text)
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(locked ? 'Chiudi' : 'Annulla'),
          ),
          if (!locked)
            FilledButton(
              onPressed: () => Navigator.pop(context, value),
              child: const Text('Salva'),
            ),
        ],
      ),
    );
    if (!mounted || result == null || result == initial) return;
    if (_sheet.locked || initial != _value(key)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Scheda aggiornata o bloccata. Modifica non applicata.',
          ),
        ),
      );
      return;
    }
    setState(() => _sheet.setText(key, result));
  }

  Widget _target(
    String key,
    String label,
    Widget child, {
    bool multiline = false,
    VoidCallback? toggle,
  }) {
    final comment = _sheet.commentFor(key);
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        key: ValueKey('compact-$key'),
        onTap: toggle == null
            ? () => _edit(key, label, multiline)
            : _sheet.locked
            ? null
            : toggle,
        onLongPress: _sheet.locked && comment == null
            ? null
            : () => showFieldCommentDialog(
                context: context,
                fieldName: label,
                initialValue: comment,
                readOnly: _sheet.locked,
                onSave: (text) {
                  if (!mounted || _sheet.locked) return;
                  if (_sheet.commentFor(key) != comment) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Il commento è cambiato. Riaprilo per modificarlo.',
                        ),
                      ),
                    );
                    return;
                  }
                  setState(() => _sheet.setComment(key, text));
                },
              ),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            child,
            if (comment != null)
              Positioned(
                right: 1,
                top: 1,
                child: Icon(
                  Icons.circle,
                  size: 7,
                  color: _palette.comment,
                  semanticLabel: 'Commento presente',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _title(String text, double size, {Color? color}) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      text,
      style: TextStyle(
        fontFamily: 'RobotoSlab',
        fontWeight: FontWeight.w700,
        fontSize: size,
        color: color ?? _ink,
      ),
    ),
  );

  Widget _field(
    String key,
    String label, {
    bool caption = true,
    double size = 20,
    bool left = false,
  }) {
    final value = _value(key);
    return _target(
      key,
      label,
      Container(
        constraints: const BoxConstraints(minHeight: 38),
        alignment: left ? Alignment.centerLeft : Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (caption)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (key == 'HPCurrent') ...[
                      Icon(Icons.favorite, size: 14, color: _ink),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      label,
                      style: TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            if (value.length > 22 && caption)
              Text(
                value,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _palette.text,
                  fontFamily: 'RobotoSlab',
                  fontSize: 16,
                ),
              )
            else
              _title(value.isEmpty ? '—' : value, size, color: _palette.text),
          ],
        ),
      ),
    );
  }

  Widget _mark(
    String key,
    String label, {
    bool expertise = false,
    bool spell = false,
  }) {
    final state = SheetCheckboxValue.fromStored(_sheet.valueFor(key));
    final active = state != SheetCheckboxValue.unchecked;
    return _target(
      key,
      label,
      Semantics(
        checked: active,
        value: state == SheetCheckboxValue.expertise ? 'Maestria' : null,
        child: Center(
          child: spell
              ? CompactSheetIcon.star.draw(_ink, size: 19, filled: active)
              : Icon(
                  switch (state) {
                    SheetCheckboxValue.unchecked => Icons.circle_outlined,
                    SheetCheckboxValue.proficient => Icons.circle,
                    SheetCheckboxValue.expertise => Icons.diamond,
                  },
                  size: 17,
                  color: _ink,
                ),
        ),
      ),
      toggle: () => setState(
        () => _sheet.setCheckbox(key, state.next(allowExpertise: expertise)),
      ),
    );
  }

  Widget _rule() => Container(
    height: 4,
    decoration: BoxDecoration(
      border: Border.symmetric(horizontal: BorderSide(color: _ink)),
    ),
  );
  Widget _line() => Divider(height: 1, thickness: 1, color: _ink);
  Widget _row(List<Widget> children, {double gap = 0}) => Row(
    spacing: gap,
    children: [for (final child in children) Expanded(child: child)],
  );
  Widget _strip(List<Widget> children) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i != 0)
            VerticalDivider(
              color: _ink,
              width: 1,
              thickness: 1,
              indent: 5,
              endIndent: 5,
            ),
          Expanded(child: child),
        ],
      ],
    ),
  );

  Widget _frame(
    Widget child, {
    bool doubleLine = false,
    BorderRadius radius = _scroll,
    double padding = 0,
  }) {
    BoxDecoration edge(BorderRadius r) => BoxDecoration(
      borderRadius: r,
      border: Border.all(color: _ink),
    );
    return Container(
      decoration: edge(radius),
      padding: EdgeInsets.all(doubleLine ? 2 : padding),
      child: doubleLine
          ? Container(
              decoration: edge(radius * .86),
              padding: EdgeInsets.all(padding),
              child: child,
            )
          : child,
    );
  }

  Widget _crest() => Row(
    children: [
      CompactSheetIcon.crest.draw(_ink, size: 34),
      Expanded(
        child: _field('CharacterName', 'Nome', caption: false, size: 34),
      ),
      CompactSheetIcon.crest.draw(_ink, size: 34),
    ],
  );

  List<Widget> _home(double height) {
    final scale = (height / 690).clamp(.84, 1.14);
    final shield = BorderRadius.vertical(
      top: const Radius.circular(9),
      bottom: Radius.elliptical(70, 34 * scale),
    );
    Widget combat(String key, String label, BorderRadius radius) => _frame(
      Padding(
        padding: EdgeInsets.symmetric(vertical: 6 * scale),
        child: _field(key, label, size: 29 * scale),
      ),
      doubleLine: true,
      radius: radius,
    );
    Widget saves(List<String> fields, bool success) => Row(
      children: [
        Icon(success ? Icons.check : Icons.close, size: 15),
        for (final (i, key) in fields.indexed)
          Expanded(
            child: SizedBox(
              height: 29 * scale,
              child: _mark(
                key,
                '${success ? 'Successo' : 'Fallimento'} ${i + 1}',
              ),
            ),
          ),
      ],
    );
    Widget stat(VerticalAbilityDef a) => _frame(
      Column(
        children: [
          _title(a.shortLabel, 15 * scale),
          SizedBox(height: 4 * scale),
          Row(
            children: [
              Expanded(
                child: _field(
                  a.modField,
                  '${a.label} · Modificatore',
                  caption: false,
                  size: 29 * scale,
                ),
              ),
              SizedBox.square(
                dimension: 36 * scale,
                child: _frame(
                  _field(
                    a.scoreField,
                    a.label,
                    caption: false,
                    size: 17 * scale,
                  ),
                  radius: BorderRadius.circular(26),
                ),
              ),
            ],
          ),
        ],
      ),
      doubleLine: true,
      padding: 7 * scale,
    );
    return [
      Column(
        children: [
          _crest(),
          const SizedBox(height: 4),
          _line(),
          _row([
            for (final f in verticalIdentityFields.take(2))
              _field(f.field, f.label, caption: false, size: 17),
          ]),
          _line(),
        ],
      ),
      _row([
        combat('AC', 'CA', shield),
        combat('Initiative', 'Iniziativa', BorderRadius.circular(60)),
        combat('Speed', 'Velocità', shield),
      ], gap: 9),
      _frame(
        _strip([
          _field('HPCurrent', 'Punti ferita', size: 36 * scale),
          _field('HPMax', 'Massimi', size: 29 * scale),
          _field('HPTemp', 'Temp.', size: 29 * scale),
        ]),
        doubleLine: true,
        radius: BorderRadius.circular(9),
      ),
      _frame(
        _strip([
          _field('HD', 'Dadi vita', size: 18),
          _field('HDTotal', 'Totali', size: 18),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              saves(verticalDeathSaveSuccesses, true),
              saves(verticalDeathSaveFailures, false),
            ],
          ),
        ]),
        radius: BorderRadius.circular(8),
      ),
      Column(
        spacing: 8,
        children: [
          for (var i = 0; i < verticalAbilities.length; i += 3)
            _row([
              for (final a in verticalAbilities.skip(i).take(3)) stat(a),
            ], gap: 8),
        ],
      ),
      Column(
        children: [
          _line(),
          _strip([
            _field('ProfBonus', 'Competenza'),
            _field('Passive', 'Perc. passiva'),
            _field('Inspiration', 'Ispirazione'),
          ]),
        ],
      ),
    ];
  }

  Widget _skills() {
    Widget skill(
      String label,
      String field,
      String check, {
      bool save = false,
    }) => Row(
      children: [
        SizedBox(
          width: 28,
          height: 40,
          child: _mark(check, 'Competenza · $label', expertise: !save),
        ),
        Expanded(
          child: _target(
            field,
            label,
            Container(
              constraints: const BoxConstraints(minHeight: 40),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      save ? 'TS' : label,
                      style: TextStyle(
                        fontSize: 13,
                        color: _ink,
                        fontWeight: save ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 34,
                    child: Center(
                      child: _title(
                        _value(field).isEmpty ? '—' : _value(field),
                        17,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
    Widget box(VerticalAbilityDef a) => _frame(
      Column(
        children: [
          Row(
            children: [
              Expanded(child: _title(a.label, 17)),
              SizedBox(
                width: 42,
                child: _field(
                  a.modField,
                  '${a.label} · Modificatore',
                  caption: false,
                  size: 18,
                ),
              ),
            ],
          ),
          _line(),
          skill(
            'Tiro salvezza · ${a.label}',
            a.saveField,
            a.saveCheckbox,
            save: true,
          ),
          for (final s in verticalSkills.where(
            (s) => s.abilityShort == a.shortLabel,
          ))
            skill(s.label, s.valueField, s.checkboxField),
        ],
      ),
      padding: 4,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        for (final column in const [
          [0, 1, 4],
          [2, 3, 5],
        ])
          Expanded(
            child: Column(
              spacing: 8,
              children: [for (final i in column) box(verticalAbilities[i])],
            ),
          ),
      ],
    );
  }

  // Le chiavi di gittata e munizioni sono condivise con le schede e i
  // commenti salvati nelle versioni precedenti, anche nei backup su Drive.
  Widget _attack(VerticalAttackDef attack, int n) {
    Widget item(
      String key,
      String label, {
      double size = 15,
      bool left = false,
    }) => _field(key, '$label $n', caption: false, size: size, left: left);
    Widget divider() => VerticalDivider(width: 1, thickness: 1, color: _ink);
    return _frame(
      Column(
        children: [
          IntrinsicHeight(
            child: Row(
              children: [
                CompactSheetIcon.sword.draw(_ink),
                Expanded(
                  flex: 4,
                  child: item(
                    attack.nameField,
                    'Attacco',
                    size: 21,
                    left: true,
                  ),
                ),
                divider(),
                Expanded(child: item(attack.bonusField, 'Bonus', size: 20)),
              ],
            ),
          ),
          _line(),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: item(attack.damageField, 'Danni e tipo'),
                ),
                divider(),
                Expanded(flex: 3, child: item('PiccoRange$n', 'Gittata')),
                divider(),
                Expanded(flex: 2, child: item('PiccoAmmo$n', 'Munizioni')),
              ],
            ),
          ),
        ],
      ),
      padding: 7,
    );
  }

  Widget _heading(String label, CompactSheetIcon icon, {bool center = false}) =>
      LayoutBuilder(
        builder: (_, bounds) => Row(
          spacing: 8,
          children: [
            if (center) Expanded(child: _rule()),
            icon.draw(_ink, size: 21),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: bounds.maxWidth * (center ? .65 : .78),
              ),
              child: _title(label, 18),
            ),
            Expanded(child: _rule()),
          ],
        ),
      );

  Widget _note(
    String key,
    String label,
    CompactSheetIcon icon,
    double height, {
    bool framed = true,
  }) {
    final body = Container(
      constraints: BoxConstraints(minHeight: height),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _heading(label, icon),
          const SizedBox(height: 9),
          Text.rich(
            buildInlineMarkdownSpan(
              _value(key),
              TextStyle(
                fontFamily: 'RobotoSlab',
                fontSize: 17,
                height: 1.45,
                color: _palette.text,
              ),
              boldColor: _palette.bold,
              italicColor: _palette.italic,
              boldItalicColor: _palette.boldItalic,
            ),
          ),
        ],
      ),
    );
    return _target(key, label, framed ? _frame(body) : body, multiline: true);
  }

  Iterable<Widget> _pairs(List<({String label, String field})> fields) sync* {
    for (var i = 0; i < fields.length; i += 2) {
      yield _strip([
        for (final f in fields.skip(i).take(2))
          _field(f.field, f.label, size: 17),
      ]);
    }
  }

  List<Widget> _magic(VerticalSpellLevelDef level) {
    final filled = level.spells.where(_written).toList();
    final empty = level.spells.where((spell) => !_written(spell)).toList();
    final prepared = filled.where(_ready).length;
    Widget tab(VerticalSpellLevelDef other) {
      final selected = other == level;
      return Semantics(
        selected: selected,
        button: true,
        label: other.title,
        child: InkWell(
          key: ValueKey('compact-level-${other.level}'),
          onTap: () => setState(() => _level = other.level),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (selected)
                Positioned.fill(
                  child: ClipPath(
                    clipper: const _Bookmark(),
                    child: ColoredBox(color: _ink),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _title(
                  other.level == 0 ? 'T' : '${other.level}',
                  19,
                  color: selected ? _paper : _ink,
                ),
              ),
              if (!selected && _known(other))
                Positioned(
                  bottom: 4,
                  child: Container(height: 2, width: 14, color: _ink),
                ),
            ],
          ),
        ),
      );
    }

    Widget spell(VerticalSpellSlotDef slot) {
      final name = slot.nameField;
      final label = '${level.title} · ${level.spells.indexOf(slot) + 1}';
      return Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: _ink)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (slot.preparedCheckbox case final key?)
              SizedBox(
                width: 32,
                child: _mark(key, '$label · Preparato', spell: true),
              ),
            Expanded(
              child: _target(
                name,
                label,
                Center(
                  child: Text(
                    _value(name),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _palette.text,
                      fontFamily: 'RobotoSlab',
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    Iterable<Widget> grid(List<VerticalSpellSlotDef> slots, int count) sync* {
      for (var i = 0; i < slots.length; i += count) {
        yield SizedBox(
          height: count == 2 ? 54 : 42,
          child: _row([
            for (var j = i; j < i + count; j++)
              j < slots.length ? spell(slots[j]) : const SizedBox.shrink(),
          ], gap: 8),
        );
      }
    }

    return [
      if (_level == 0)
        _strip([
          _field('SpellcastingAbility 2', 'Caratteristica'),
          _field('SpellSaveDC  2', 'CD'),
          _field('SpellAtkBonus 2', 'Attacco'),
        ])
      else
        Row(
          children: [
            Expanded(child: _title('Livello $_level', 20)),
            Expanded(
              flex: 2,
              child: _frame(
                _strip([
                  _field(level.slotsTotalField!, 'Slot totali'),
                  _field(level.slotsExpendedField!, 'Usati'),
                ]),
                doubleLine: true,
              ),
            ),
          ],
        ),
      Column(
        children: [
          _line(),
          SizedBox(
            height: 46,
            child: _row([
              for (final l in verticalSpellLevels)
                SizedBox(height: 46, child: tab(l)),
            ]),
          ),
        ],
      ),
      _heading(
        _level == 0
            ? 'Trucchetti   ${filled.length} / ${level.spells.length}'
            : 'Preparati   $prepared / ${filled.length}',
        CompactSheetIcon.book,
        center: true,
      ),
      ...grid(filled, 2),
      ...grid(empty, 3),
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 7,
          children: [
            SizedBox(width: 42, child: _line()),
            for (final size in [11.0, 18.0, 11.0])
              CompactSheetIcon.star.draw(_ink, size: size, filled: size == 18),
            SizedBox(width: 42, child: _line()),
          ],
        ),
      ),
    ];
  }
}

class _Bookmark extends CustomClipper<Path> {
  const _Bookmark();
  @override
  Path getClip(Size size) => Path()
    ..moveTo(2, 0)
    ..lineTo(size.width - 2, 0)
    ..lineTo(size.width - 2, size.height)
    ..lineTo(size.width / 2, size.height * .81)
    ..lineTo(2, size.height)
    ..close();
  @override
  bool shouldReclip(_Bookmark oldClipper) => false;
}
