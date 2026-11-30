import 'dart:math' as matematica;

import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/movimiento.dart';

/// Aparece con un fundido y un pequeño deslizamiento hacia arriba.
/// Cada posición espera 40 ms más que la anterior (máximo 8 posiciones).
class EntradaEscalonada extends StatelessWidget {
  final int posicion;
  final Widget child;

  const EntradaEscalonada({
    super.key,
    required this.posicion,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (Movimiento.estanReducidas(context)) return child;

    const duracionBaseEnMilisegundos = 300;
    final retrasoEnMilisegundos = matematica.min(posicion, 8) * 40;
    final duracionTotalEnMilisegundos =
        duracionBaseEnMilisegundos + retrasoEnMilisegundos;

    final curvaConRetraso = Interval(
      retrasoEnMilisegundos / duracionTotalEnMilisegundos,
      1.0,
      curve: Curves.easeOutCubic,
    );

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: duracionTotalEnMilisegundos),
      curve: curvaConRetraso,
      builder: (contexto, progreso, hijo) {
        return Opacity(
          opacity: progreso,
          child: Transform.translate(
            offset: Offset(0, (1 - progreso) * 16),
            child: hijo,
          ),
        );
      },
      child: child,
    );
  }
}