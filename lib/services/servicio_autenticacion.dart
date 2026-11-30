import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:techhelp/models/perfil_usuario.dart';
import 'package:techhelp/services/servicio_supabase.dart';
import 'package:techhelp/utils/constantes_app.dart';

/// Error con un mensaje listo para mostrarle a la persona (en español).
class ErrorAutenticacion implements Exception {
  final String mensaje;
  const ErrorAutenticacion(this.mensaje);

  @override
  String toString() => mensaje;
}

/// Inicio de sesión, cierre de sesión y consulta del perfil con su rol.
class ServicioAutenticacion {
  ServicioAutenticacion._();

  static const String _mensajeSinConexion =
      'No se pudo conectar. Revisa tu internet e inténtalo de nuevo.';

  static const List<String> _rolesValidos = [
    Roles.solicitante,
    Roles.tecnico,
    Roles.administrador,
  ];

  /// Indica si hay una sesión guardada en el teléfono.
  static bool get haySesionActiva =>
      ServicioSupabase.cliente.auth.currentSession != null;

  /// Inicia sesión y devuelve el perfil (con su rol).
  static Future<PerfilUsuario> iniciarSesion({
    required String correo,
    required String contrasena,
  }) async {
    try {
      final respuesta = await ServicioSupabase.cliente.auth.signInWithPassword(
        email: correo.trim(),
        password: contrasena,
      );

      if (respuesta.user == null) {
        throw const ErrorAutenticacion(
          'No se pudo iniciar sesión. Inténtalo de nuevo.',
        );
      }
    } on ErrorAutenticacion {
      rethrow;
    } on AuthException catch (error) {
      throw ErrorAutenticacion(_traducirErrorDeAutenticacion(error));
    } catch (_) {
      throw const ErrorAutenticacion(_mensajeSinConexion);
    }

    // La sesión ya está abierta. Si falla la lectura del perfil,
    // se cierra la sesión para no dejar una cuenta "a medias".
    try {
      return await obtenerPerfilDelUsuarioActual();
    } catch (_) {
      await cerrarSesion();
      rethrow;
    }
  }

  /// Lee el perfil de la persona que tiene la sesión abierta.
  static Future<PerfilUsuario> obtenerPerfilDelUsuarioActual() async {
    final usuarioActual = ServicioSupabase.cliente.auth.currentUser;

    if (usuarioActual == null) {
      throw const ErrorAutenticacion(
        'Tu sesión no está activa. Inicia sesión de nuevo.',
      );
    }

    try {
      final datosDelPerfil = await ServicioSupabase.cliente
          .from('perfiles')
          .select()
          .eq('id', usuarioActual.id)
          .maybeSingle();

      if (datosDelPerfil == null) {
        throw const ErrorAutenticacion(
          'Tu cuenta no tiene un perfil asignado. Contacta al administrador.',
        );
      }

      final perfil = PerfilUsuario.desdeMapa(datosDelPerfil);

      if (!_rolesValidos.contains(perfil.rol)) {
        throw const ErrorAutenticacion(
          'Tu cuenta tiene un rol no reconocido. Contacta al administrador.',
        );
      }

      return perfil;
    } on ErrorAutenticacion {
      rethrow;
    } on PostgrestException {
      throw const ErrorAutenticacion(
        'No se pudo leer tu perfil. Inténtalo de nuevo.',
      );
    } catch (_) {
      throw const ErrorAutenticacion(_mensajeSinConexion);
    }
  }

  /// Cierra la sesión. Si no hay internet, igual se intenta salir sin fallar.
  static Future<void> cerrarSesion() async {
    try {
      await ServicioSupabase.cliente.auth.signOut();
    } catch (_) {
      // Se ignora: lo importante es que la persona vuelva al login.
    }
  }

    // ---------------------------------------------------------------
  // REGISTRO Y RECUPERACIÓN DE CONTRASEÑA
  // ---------------------------------------------------------------

  /// Avisa cuando se inicia sesión (por ejemplo, al abrir el enlace
  /// de confirmación del correo).
  static Stream<void> get cuandoSeIniciaSesion =>
      ServicioSupabase.cliente.auth.onAuthStateChange
          .where((estado) => estado.event == AuthChangeEvent.signedIn)
          .map<void>((_) {});

  /// Avisa cuando se abre el enlace de recuperación de contraseña.
  static Stream<void> get cuandoSeAbreEnlaceDeRecuperacion =>
      ServicioSupabase.cliente.auth.onAuthStateChange
          .where((estado) => estado.event == AuthChangeEvent.passwordRecovery)
          .map<void>((_) {});

  /// Crea una cuenta de estudiante. Supabase envía un correo de confirmación.
  /// El rol nunca se envía: el perfil nace siempre como "solicitante".
  static Future<void> registrarEstudiante({
    required String nombreCompleto,
    required String correo,
    required String contrasena,
  }) async {
    try {
      final respuesta = await ServicioSupabase.cliente.auth.signUp(
        email: correo.trim().toLowerCase(),
        password: contrasena,
        data: {'nombre_completo': nombreCompleto.trim()},
        emailRedirectTo: EnlacesApp.confirmacionDeRegistro,
      );

      // Si ya hay sesión, significa que la confirmación por correo está
      // desactivada en Supabase. Se cierra y se avisa.
      if (respuesta.session != null) {
        await cerrarSesion();
        throw const ErrorAutenticacion(
          'La verificación de correo está desactivada en el servidor. '
          'Avisa al administrador.',
        );
      }
    } on ErrorAutenticacion {
      rethrow;
    } on AuthException catch (error) {
      throw ErrorAutenticacion(_traducirErrorDeRegistro(error));
    } catch (_) {
      throw const ErrorAutenticacion(_mensajeSinConexion);
    }
  }

  /// Envía el correo para restablecer la contraseña.
  /// A propósito NO revela si el correo existe o no.
  static Future<void> enviarCorreoDeRecuperacion(String correo) async {
    try {
      await ServicioSupabase.cliente.auth.resetPasswordForEmail(
        correo.trim().toLowerCase(),
        redirectTo: EnlacesApp.recuperacionDeContrasena,
      );
    } on AuthException catch (error) {
      if (_esLimiteDeCorreos(error)) {
        throw const ErrorAutenticacion(_mensajeLimiteDeCorreos);
      }
      if (error.statusCode?.startsWith('5') == true) {
        throw const ErrorAutenticacion(
          'No se pudo enviar el correo. Inténtalo más tarde.',
        );
      }
      // Cualquier otro motivo se oculta para no revelar qué correos existen.
    } catch (_) {
      throw const ErrorAutenticacion(_mensajeSinConexion);
    }
  }

  /// Cambia la contraseña de la sesión abierta (después del enlace del correo).
  static Future<void> actualizarContrasena(String contrasenaNueva) async {
    try {
      await ServicioSupabase.cliente.auth.updateUser(
        UserAttributes(password: contrasenaNueva),
      );
    } on AuthException catch (error) {
      final mensajeEnMinuscula = error.message.toLowerCase();

      if (error.code == 'same_password' ||
          mensajeEnMinuscula.contains('different from the old')) {
        throw const ErrorAutenticacion(
          'La contraseña nueva debe ser distinta a la anterior.',
        );
      }
      if (error.code == 'weak_password') {
        throw const ErrorAutenticacion(
          'La contraseña es demasiado débil. Usa letras, números y '
          'más caracteres.',
        );
      }
      throw const ErrorAutenticacion(
        'No se pudo cambiar la contraseña. Pide un enlace nuevo.',
      );
    } catch (_) {
      throw const ErrorAutenticacion(_mensajeSinConexion);
    }
  }

  static const String _mensajeLimiteDeCorreos =
      'Se enviaron demasiados correos. Espera unos minutos e inténtalo '
      'de nuevo.';

  static bool _esLimiteDeCorreos(AuthException error) {
    return error.code == 'over_email_send_rate_limit' ||
        error.code == 'over_request_rate_limit' ||
        error.message.toLowerCase().contains('rate limit');
  }

  static String _traducirErrorDeRegistro(AuthException error) {
    final mensajeEnMinuscula = error.message.toLowerCase();

    if (_esLimiteDeCorreos(error)) {
      return _mensajeLimiteDeCorreos;
    }
    if (error.code == 'weak_password') {
      return 'La contraseña es demasiado débil. Usa letras, números y '
          'más caracteres.';
    }
    if (error.code == 'user_already_exists') {
      return 'Ese correo ya está registrado. Inicia sesión o recupera tu '
          'contraseña.';
    }
    if (mensajeEnMinuscula.contains('database error') ||
        mensajeEnMinuscula.contains('institucional')) {
      return 'Solo se permite el registro con correo institucional '
          '(@${DominiosPermitidos.ejemplo}).';
    }

    return 'No se pudo crear la cuenta. Revisa tus datos e inténtalo de '
        'nuevo.';
  }

  static String _traducirErrorDeAutenticacion(AuthException error) {
    final mensajeEnMinuscula = error.message.toLowerCase();

    if (error.code == 'invalid_credentials' ||
        mensajeEnMinuscula.contains('invalid login credentials')) {
      return 'Correo o contraseña incorrectos.';
    }

    if (error.code == 'email_not_confirmed' ||
        mensajeEnMinuscula.contains('email not confirmed')) {
      return 'Tu cuenta aún no está confirmada. Contacta al administrador.';
    }

    if (error.code == 'over_request_rate_limit' ||
        mensajeEnMinuscula.contains('rate limit')) {
      return 'Demasiados intentos. Espera unos minutos e inténtalo de nuevo.';
    }

    return 'No se pudo iniciar sesión. Revisa tu conexión a internet e '
        'inténtalo de nuevo.';
  }
}