import 'package:flutter/material.dart';

import '../models/daggerheart_card.dart';

/// Mostra il corpo e il piè di pagina alla stessa scala, senza riservare
/// spazio al logo e alle righe bianche del formato da stampa.
class DaggerheartCardArt extends StatelessWidget {
  const DaggerheartCardArt({super.key, required this.card, this.cacheWidth});

  final DaggerheartCardDef card;
  final int? cacheWidth;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      card.asset,
      width: 500,
      height: 700,
      fit: BoxFit.fill,
      cacheWidth: cacheWidth,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    final bodyHeight = (card.bodyBottom - card.bodyTop).toDouble();
    return AspectRatio(
      aspectRatio: card.compactAspectRatio,
      child: FittedBox(
        child: SizedBox(
          width: 500,
          height: bodyHeight + 40,
          child: Stack(
            children: [
              Positioned(top: -card.bodyTop.toDouble(), left: 0, child: image),
              Positioned(
                top: bodyHeight,
                left: 0,
                child: ClipRect(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    heightFactor: 40 / 700,
                    child: image,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
