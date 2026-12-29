import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

/// Acercar y mover, pero siempre con el norte arriba.
const fixedNorth = InteractionOptions(
    flags: InteractiveFlag.all & ~InteractiveFlag.rotate);

/// Crédito que exige la licencia de los mapas.
class MapCredit extends StatelessWidget {
  const MapCredit({super.key});

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.bottomRight,
        child: ColoredBox(
          color: Theme.of(context).cardColor.withValues(alpha: 0.85),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Text('© OpenStreetMap',
                style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurface)),
          ),
        ),
      );
}
