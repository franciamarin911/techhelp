import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:techhelp/models/perfil_usuario.dart';
import 'package:techhelp/services/servicio_supabase.dart';

/// Error con un mensaje listo para mostrarle a la persona (en español).
class ErrorUsuarios implements Exception {
  final String mensaje;
  const ErrorUsuarios(this.mensaje);

  @override
  String toString() => mensaje;
}

/// Gestión de usuarios (solo para el administrador).
///
/// Crear cuentas, activar/desactivar y restablecer contraseñas pasan por la
/// Edge Function "gestionar-usuarios", porque requieren permisos que la app
/// nunca debe tener.
class ServicioUsuarios {
  ServicioUsuarios._();

  static const String _nombreDeLaFuncion = 'gestionar-usuarios';

  static const String _mensajeSinConexion =
      'No se pudo conectar. Revisa tu internet e inténtalo de nuevo.';

  /// Todos los usuarios, ordenados por rol y nombre.
  static Future<List<PerfilUsuario>> listarUsuarios() async {
    try {
      final filas = await ServicioSupabase.cliente
          .from('perfiles')
          .select()
          .order('rol', ascending: true)
          .order('nombre_completo', ascending: true);

      return filas.map((fila) => PerfilUsuario.desdeMapa(fila)).toList();
    } on PostgrestException {
      throw const ErrorUsuarios(
        'No se pudo cargar la lista de usuarios. Inténtalo de nuevo.',
      );
    } catch (_) {
      throw const ErrorUsuarios(_mensajeSinConexion);
    }
  }

  static Future<void> crearTecnico({
    required String nombreCompleto,
    required String correo,
    required String contrasenaInicial,
  }) {
    return _invocarFuncion({
      'accion': 'crear_tecnico',
      'nombre': nombreCompleto.trim(),
      'correo': correo.trim().toLowerCase(),
      'contrasena': contrasenaInicial,
    });
  }

  static Future<void> cambiarEstadoActivo({
    required String idDelUsuario,
    required bool activo,
  }) {
    return _invocarFuncion({
      'accion': 'cambiar_activo',
      'id': idDelUsuario,
      'activo': activo,
    });
  }

  static Future<void> restablecerContrasena({
    required String idDelUsuario,
    required String contrasenaNueva,
  }) {
    return _invocarFuncion({
      'accion': 'restablecer_contrasena',
      'id': idDelUsuario,
      'contrasena': contrasenaNueva,
    });
  }

  /// Cambiar el nombre no necesita la función: la seguridad (RLS) de la base
  /// ya permite que solo el administrador lo haga.
  static Future<void> cambiarNombre({
    required String idDelUsuario,
    required String nombreNuevo,
  }) async {
    try {
      final filasActualizadas = await ServicioSupabase.cliente
          .from('perfiles')
          .update({'nombre_completo': nombreNuevo.trim()})
          .eq('id', idDelUsuario)
          .select();

      if (filasActualizadas.isEmpty) {
        throw const ErrorUsuarios(
          'No tienes permiso para cambiar ese nombre.',
        );
      }
    } on ErrorUsuarios {
      rethrow;
    } on PostgrestException {
      throw const ErrorUsuarios(
        'No se pudo cambiar el nombre. Inténtalo de nuevo.',
      );
    } catch (_) {
      throw const ErrorUsuarios(_mensajeSinConexion);
    }
  }

  static Future<void> _invocarFuncion(Map<String, dynamic> cuerpo) async {
    try {
      await ServicioSupabase.cliente.functions.invoke(
        _nombreDeLaFuncion,
        body: cuerpo,
      );
    } on FunctionException catch (error) {
      var mensaje = 'No se pudo completar la acción. Inténtalo de nuevo.';

      final detalles = error.details;
      if (detalles is Map && detalles['mensaje'] is String) {
        mensaje = detalles['mensaje'] as String;
      } else if (error.status == 401 || error.status == 403) {
        mensaje = 'No tienes permiso para realizar esta acción.';
      }

      throw ErrorUsuarios(mensaje);
    } catch (_) {
      throw const ErrorUsuarios(_mensajeSinConexion);
    }
  }
}