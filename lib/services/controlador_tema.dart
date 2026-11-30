import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Guarda y avisa qué tema eligió la persona: sistema, claro u oscuro.
class ControladorTema extends ChangeNotifier {
  static const String _claveGuardada = 'modo_de_tema';

  ThemeMode _modo = ThemeMode.system;
  ThemeMode get modo => _modo;

  /// Lee la preferencia guardada al abrir la app.
  /// Si falla, se queda en "automático" sin molestar a la persona.
  Future<void> cargar() async {
    try {
      final preferencias = await SharedPreferences.getInstance();
      final valorGuardado = preferencias.getString(_claveGuardada);

      _modo = switch (valorGuardado) {
        'claro' => ThemeMode.light,
        'oscuro' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
    } catch (_) {
      _modo = ThemeMode.system;
    }
    notifyListeners();
  }

  Future<void> cambiar(ThemeMode nuevoModo) async {
    if (nuevoModo == _modo) return;

    _modo = nuevoModo;
    notifyListeners();

    try {
      final preferencias = await SharedPreferences.getInstance();
      final valorParaGuardar = switch (nuevoModo) {
        ThemeMode.light => 'claro',
        ThemeMode.dark => 'oscuro',
        ThemeMode.system => 'sistema',
      };
      await preferencias.setString(_claveGuardada, valorParaGuardar);
    } catch (_) {
      // Si no se pudo guardar, el tema igual cambia en esta sesión.
    }
  }
}

/// Instancia única que usa toda la app.
final ControladorTema controladorTema = ControladorTema();