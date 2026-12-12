import '../models/game_system.dart';
import '../models/sheet_field.dart';
import 'sheet_controller.dart';

/// Anche gli slot segnati nella vista PDF oltre il limite configurato
/// devono essere visibili e conteggiati allo stesso modo nel Vault.
extension DaggerheartVitals on SheetController {
  int get stressMax => _effectiveMax(
    'DH_Stress_',
    (character.daggerheartClass ?? DaggerheartClass.blank).startingStress,
  );
  int get hpMax => _effectiveMax(
    'DH_HP_',
    (character.daggerheartClass ?? DaggerheartClass.blank).startingHp,
  );

  int _effectiveMax(String prefix, int initial) {
    final raw = valueFor('${prefix}Max')?.toString().trim();
    final configured = (int.tryParse(raw ?? '') ?? initial).clamp(1, 12);
    for (var i = 12; i > configured; i--) {
      if (SheetCheckboxValue.fromStored(valueFor('$prefix$i')) !=
          SheetCheckboxValue.unchecked) {
        return i;
      }
    }
    return configured;
  }
}
