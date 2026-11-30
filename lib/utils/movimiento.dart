import 'package:material_ui/material_ui.dart';

/// Duraciones y curvas de todas las animaciones de TECHHELP.
/// Si el teléfono tiene activado "Quitar animaciones", todas se anulan.
class Movimiento {
  Movimiento._();

  static const Duration rapido = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
  static const Duration lento = Duration(milliseconds: 600);
  static const Curve curva = Curves.easeOutCubic;

  /// Verdadero si la persona pidió reducir las animaciones en su teléfono.
  static bool estanReducidas(BuildContext contexto) =>
      MediaQuery.disableAnimationsOf(contexto);

  /// Devuelve la duración pedida, o cero si hay que reducir el movimiento.
  static Duration duracion(BuildContext contexto, Duration duracionNormal) {
    return estanReducidas(contexto) ? Duration.zero : duracionNormal;
  }
}