import 'package:techhelp/services/servicio_supabase.dart';
import 'package:techhelp/utils/constantes_app.dart';

/// Lista de categorías en memoria. Empieza con las categorías básicas y se
/// actualiza con las de Supabase después de iniciar sesión.
class CatalogoCategorias {
  CatalogoCategorias._();

  static Map<String, String> _nombres =
      Map<String, String>.of(CategoriasTicket.nombresVisibles);
  static Map<String, String> _activas =
      Map<String, String>.of(CategoriasTicket.nombresVisibles);

  /// Todas (incluidas las desactivadas): sirve para mostrar solicitudes viejas.
  static Map<String, String> get nombres => _nombres;

  /// Solo las disponibles para crear solicitudes nuevas.
  static Map<String, String> get activas => _activas;

  static String nombreDe(String clave) => _nombres[clave] ?? clave;

  /// Nunca lanza errores: si falla, se conservan las categorías anteriores.
  static Future<void> cargar() async {
    try {
      final filas = await ServicioSupabase.cliente
          .from('categorias')
          .select()
          .order('nombre', ascending: true);

      final todas = <String, String>{};
      final activas = <String, String>{};

      for (final fila in filas) {
        final clave = fila['clave'] as String;
        final nombre = fila['nombre'] as String;
        todas[clave] = nombre;
        if (fila['activa'] == true) activas[clave] = nombre;
      }

      if (todas.isNotEmpty) {
        _nombres = todas;
        _activas = activas;
      }
    } catch (_) {
      // Se conserva lo que ya había.
    }
  }
}