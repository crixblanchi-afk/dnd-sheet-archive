import 'package:flutter/widgets.dart';

import '../data/sheet_view_preferences.dart';

/// Mantiene il trascinamento nativo. La velocità regola l'assestamento
/// al rilascio, anche se lo Scrollable riusa la stessa posizione.
class SheetPagePhysics extends PageScrollPhysics {
  const SheetPagePhysics(this.speed, {super.parent});
  final PageSpeed Function() speed;

  @override
  SheetPagePhysics applyTo(ScrollPhysics? ancestor) =>
      SheetPagePhysics(speed, parent: buildParent(ancestor));

  @override
  SpringDescription get spring {
    final seconds = switch (speed()) {
      PageSpeed.instant => .006,
      PageSpeed.fast => .14,
      PageSpeed.normal => .30,
      PageSpeed.slow => .55,
    };
    final frequency = 10 / seconds;
    return SpringDescription.withDampingRatio(
      mass: 1,
      stiffness: frequency * frequency,
      ratio: 1,
    );
  }
}
