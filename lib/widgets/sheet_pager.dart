import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../data/sheet_view_preferences.dart';

/// In modalità istantanea il gesto sceglie la pagina senza trascinare
/// il foglio. Il PageView resta montato anche quando cambia la velocità.
class SheetPager extends StatefulWidget {
  const SheetPager({
    super.key,
    required this.controller,
    required this.speed,
    required this.itemCount,
    required this.itemBuilder,
    required this.onPageChanged,
    this.allowImplicitScrolling = false,
  });
  final PageController controller;
  final PageSpeed speed;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final ValueChanged<int> onPageChanged;
  final bool allowImplicitScrolling;

  @override
  State<SheetPager> createState() => _SheetPagerState();
}

class _SheetPagerState extends State<SheetPager> {
  double _distance = 0;

  void _endSwipe(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (_distance.abs() < 48 && velocity.abs() < 500) return;
    final direction = velocity.abs() >= 500 ? velocity : _distance;
    final forward = Directionality.of(context) == TextDirection.ltr
        ? direction < 0
        : direction > 0;
    final target = widget.controller.page!.round() + (forward ? 1 : -1);
    if (target >= 0 && target < widget.itemCount) {
      widget.controller.jumpToPage(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final instant = widget.speed == PageSpeed.instant;
    return GestureDetector(
      dragStartBehavior: DragStartBehavior.down,
      onHorizontalDragStart: instant ? (_) => _distance = 0 : null,
      onHorizontalDragUpdate: instant
          ? (details) => _distance += details.delta.dx
          : null,
      onHorizontalDragEnd: instant ? _endSwipe : null,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: {
            ...ScrollConfiguration.of(context).dragDevices,
            PointerDeviceKind.mouse,
          },
        ),
        child: PageView.builder(
          controller: widget.controller,
          pageSnapping: false,
          physics: instant
              ? const NeverScrollableScrollPhysics()
              : _SheetPagePhysics(() => widget.speed),
          allowImplicitScrolling: widget.allowImplicitScrolling,
          itemCount: widget.itemCount,
          onPageChanged: widget.onPageChanged,
          itemBuilder: widget.itemBuilder,
        ),
      ),
    );
  }
}

/// Mantiene il trascinamento nativo. La velocità regola l'assestamento
/// al rilascio, anche se lo Scrollable riusa la stessa posizione.
class _SheetPagePhysics extends PageScrollPhysics {
  const _SheetPagePhysics(this.speed, {super.parent});
  final PageSpeed Function() speed;

  @override
  _SheetPagePhysics applyTo(ScrollPhysics? ancestor) =>
      _SheetPagePhysics(speed, parent: buildParent(ancestor));

  @override
  SpringDescription get spring {
    final milliseconds = speed().ms;
    if (milliseconds == 0) return super.spring;
    final seconds = milliseconds / 1000;
    final frequency = 10 / seconds;
    return SpringDescription.withDampingRatio(
      mass: 1,
      stiffness: frequency * frequency,
      ratio: 1,
    );
  }
}
