import 'package:techhelp/services/servicio_supabase.dart';

/// Consultas sencillas sobre la tabla "perfiles".
class ServicioPerfiles {
  ServicioPerfiles._();

  /// Devuelve un mapa "id de la persona -> nombre completo".
  ///
  /// Los nombres son un dato de apoyo (no críticos): si no se pueden leer
  /// (sin internet o sin permiso), devuelve un mapa vacío y la pantalla
  /// muestra "Sin información".
  static Future<Map<String, String>> obtenerNombresPorId(
    List<String> idsDePersonas,
  ) async {
    if (idsDePersonas.isEmpty) return {};

    try {
      final filas = await ServicioSupabase.cliente
          .from('perfiles')
          .select('id, nombre_completo')
          .inFilter('id', idsDePersonas);

      return {
        for (final fila in filas)
          fila['id'] as String: fila['nombre_completo'] as String,
      };
    } catch (_) {
      return {};
    }
  }
}