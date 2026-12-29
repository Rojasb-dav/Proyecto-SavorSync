import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';

/// Ventana ancha. Fuera de la web se mide el lado corto: un teléfono girado sigue siendo teléfono.
bool isWideAuth(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return (kIsWeb ? size.width : size.shortestSide) >= 600;
}

/// Cuerpo de las pantallas de acceso: una tarjeta centrada en ventanas anchas.
/// En ancho de teléfono conserva el desplazamiento y los márgenes de siempre.
class AuthBody extends StatelessWidget {
  const AuthBody({
    super.key,
    required this.child,
    this.header,
    this.centered = false,
  });

  static const double cardWidth = 460;

  final Widget child;

  /// Ocupa todo el ancho, por encima de los márgenes.
  final Widget? header;

  /// Centra el contenido también en ancho de teléfono.
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final padded = Padding(padding: const EdgeInsets.all(24), child: child);
    final content = header == null
        ? padded
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [header!, padded],
          );
    if (!isWideAuth(context)) {
      final scroll = SingleChildScrollView(child: content);
      return centered ? Center(child: scroll) : scroll;
    }
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: SizedBox(
          width: cardWidth,
          child: Card(
            margin: EdgeInsets.zero,
            color: context.card,
            elevation: 2,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: context.line),
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}
