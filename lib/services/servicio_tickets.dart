import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/services/servicio_supabase.dart';
import 'package:techhelp/utils/constantes_app.dart';

/// Error con un mensaje listo para mostrarle a la persona (en español).
class ErrorTickets implements Exception {
  final String mensaje;
  const ErrorTickets(this.mensaje);

  @override
  String toString() => mensaje;
}

/// Crear, consultar y atender solicitudes de soporte técnico.
class ServicioTickets {
  ServicioTickets._();

  static const String _mensajeSinConexion =
      'No se pudo conectar. Revisa tu internet e inténtalo de nuevo.';

  static const String _mensajeSesionInactiva =
      'Tu sesión no está activa. Inicia sesión de nuevo.';

  // ---------------------------------------------------------------
  // SOLICITANTE
  // ---------------------------------------------------------------

  /// Guarda una solicitud nueva a nombre de la persona con la sesión abierta.
  ///
  /// Solo se envían los campos que la persona puede escribir.
  /// El estado ("pendiente") y las fechas los pone la base de datos.
    static Future<String> crearTicket({
    required String titulo,
    required String descripcion,
    required String categoria,
    required String prioridad,
    required String ubicacion,
  }) async {
    final idDelUsuario = _obtenerIdDelUsuarioActual();

    try {
      final filaCreada = await ServicioSupabase.cliente
          .from('tickets')
          .insert({
            'titulo': titulo.trim(),
            'descripcion': descripcion.trim(),
            'categoria': categoria,
            'prioridad': prioridad,
            'ubicacion': ubicacion.trim(),
            'creado_por': idDelUsuario,
          })
          .select('id')
          .single();

      return filaCreada['id'] as String;
    } on PostgrestException catch (error) {
      throw ErrorTickets(_traducirErrorDeLaBaseDeDatos(error));
    } catch (_) {
      throw const ErrorTickets(_mensajeSinConexion);
    }
  }

  /// Solicitudes creadas por la persona con la sesión abierta,
  /// de la más reciente a la más antigua.
  static Future<List<Ticket>> listarMisTickets() async {
    final idDelUsuario = _obtenerIdDelUsuarioActual();

    try {
      final filas = await ServicioSupabase.cliente
          .from('tickets')
          .select()
          .eq('creado_por', idDelUsuario)
          .order('creado_en', ascending: false);

      return filas.map((fila) => Ticket.desdeMapa(fila)).toList();
    } on PostgrestException catch (error) {
      throw ErrorTickets(_traducirErrorDeLaBaseDeDatos(error));
    } catch (_) {
      throw const ErrorTickets(_mensajeSinConexion);
    }
  }

  // ---------------------------------------------------------------
  // DETALLE (los tres roles; la seguridad RLS decide qué se puede ver)
  // ---------------------------------------------------------------

  static Future<Ticket> obtenerTicketPorId(String idDelTicket) async {
    try {
      final fila = await ServicioSupabase.cliente
          .from('tickets')
          .select()
          .eq('id', idDelTicket)
          .maybeSingle();

      if (fila == null) {
        throw const ErrorTickets(
          'No se encontró la solicitud o no tienes permiso para verla.',
        );
      }

      return Ticket.desdeMapa(fila);
    } on ErrorTickets {
      rethrow;
    } on PostgrestException catch (error) {
      throw ErrorTickets(_traducirErrorDeLaBaseDeDatos(error));
    } catch (_) {
      throw const ErrorTickets(_mensajeSinConexion);
    }
  }

  // ---------------------------------------------------------------
  // TÉCNICO
  // ---------------------------------------------------------------

  /// Solicitudes pendientes que nadie ha tomado (las más antiguas primero).
  static Future<List<Ticket>> listarTicketsSinAsignar() async {
    _obtenerIdDelUsuarioActual();

    try {
      final filas = await ServicioSupabase.cliente
          .from('tickets')
          .select()
          .eq('estado', EstadosTicket.pendiente)
          .isFilter('asignado_a', null)
          .order('creado_en', ascending: true);

      return filas.map((fila) => Ticket.desdeMapa(fila)).toList();
    } on PostgrestException catch (error) {
      throw ErrorTickets(_traducirErrorDeLaBaseDeDatos(error));
    } catch (_) {
      throw const ErrorTickets(_mensajeSinConexion);
    }
  }

  /// Solicitudes que el técnico con la sesión abierta tiene a su cargo.
  static Future<List<Ticket>> listarTicketsAsignadosAMi() async {
    final idDelUsuario = _obtenerIdDelUsuarioActual();

    try {
      final filas = await ServicioSupabase.cliente
          .from('tickets')
          .select()
          .eq('asignado_a', idDelUsuario)
          .order('actualizado_en', ascending: false);

      return filas.map((fila) => Ticket.desdeMapa(fila)).toList();
    } on PostgrestException catch (error) {
      throw ErrorTickets(_traducirErrorDeLaBaseDeDatos(error));
    } catch (_) {
      throw const ErrorTickets(_mensajeSinConexion);
    }
  }

  /// El técnico se asigna una solicitud pendiente.
  ///
  /// La condición "sigue pendiente y sin técnico" evita pisar a otro técnico
  /// que la haya tomado un instante antes.
  static Future<Ticket> tomarTicket(String idDelTicket) async {
    final idDelUsuario = _obtenerIdDelUsuarioActual();

    try {
      final filasActualizadas = await ServicioSupabase.cliente
          .from('tickets')
          .update({
            'estado': EstadosTicket.asignado,
            'asignado_a': idDelUsuario,
          })
          .eq('id', idDelTicket)
          .eq('estado', EstadosTicket.pendiente)
          .isFilter('asignado_a', null)
          .select();

      if (filasActualizadas.isEmpty) {
        throw const ErrorTickets(
          'Esta solicitud ya fue tomada por otra persona. '
          'Actualiza la pantalla.',
        );
      }

      return Ticket.desdeMapa(filasActualizadas.first);
    } on ErrorTickets {
      rethrow;
    } on PostgrestException catch (error) {
      throw ErrorTickets(_traducirErrorDeLaBaseDeDatos(error));
    } catch (_) {
      throw const ErrorTickets(_mensajeSinConexion);
    }
  }

  /// El técnico responsable cambia el estado de su solicitud.
  ///
  /// Solo se actualiza si el ticket sigue en [estadoActual] y es del técnico.
  static Future<Ticket> cambiarEstado({
    required String idDelTicket,
    required String estadoActual,
    required String estadoNuevo,
  }) async {
    final idDelUsuario = _obtenerIdDelUsuarioActual();

    try {
      final filasActualizadas = await ServicioSupabase.cliente
          .from('tickets')
          .update({'estado': estadoNuevo})
          .eq('id', idDelTicket)
          .eq('estado', estadoActual)
          .eq('asignado_a', idDelUsuario)
          .select();

      if (filasActualizadas.isEmpty) {
        throw const ErrorTickets(
          'La solicitud cambió mientras la mirabas. '
          'Actualiza la pantalla e inténtalo de nuevo.',
        );
      }

      return Ticket.desdeMapa(filasActualizadas.first);
    } on ErrorTickets {
      rethrow;
    } on PostgrestException catch (error) {
      throw ErrorTickets(_traducirErrorDeLaBaseDeDatos(error));
    } catch (_) {
      throw const ErrorTickets(_mensajeSinConexion);
    }
  }

  // ---------------------------------------------------------------
  // ADMINISTRADOR
  // ---------------------------------------------------------------

  /// Todas las solicitudes del sistema, de la más reciente a la más antigua.
  ///
  /// Quien decide qué filas se devuelven es la seguridad (RLS) de la base de
  /// datos: solo el administrador recibe todas; los demás roles recibirían
  /// únicamente lo que ya tienen permitido ver.
  static Future<List<Ticket>> listarTodosLosTickets() async {
    _obtenerIdDelUsuarioActual();

    try {
      final filas = await ServicioSupabase.cliente
          .from('tickets')
          .select()
          .order('creado_en', ascending: false);

      return filas.map((fila) => Ticket.desdeMapa(fila)).toList();
    } on PostgrestException catch (error) {
      throw ErrorTickets(_traducirErrorDeLaBaseDeDatos(error));
    } catch (_) {
      throw const ErrorTickets(_mensajeSinConexion);
    }
  }
  // ---------------------------------------------------------------
  // Apoyo interno
  // ---------------------------------------------------------------

  static String _obtenerIdDelUsuarioActual() {
    final usuarioActual = ServicioSupabase.cliente.auth.currentUser;

    if (usuarioActual == null) {
      throw const ErrorTickets(_mensajeSesionInactiva);
    }

    return usuarioActual.id;
  }

  static String _traducirErrorDeLaBaseDeDatos(PostgrestException error) {
    // 42501 = la seguridad (RLS) no permite la acción.
    if (error.code == '42501') {
      return 'No tienes permiso para realizar esta acción.';
    }

    // 23514 = algún dato no cumple las reglas de la tabla.
    if (error.code == '23514') {
      return 'Algún dato no cumple las reglas permitidas. '
          'Revisa lo que escribiste.';
    }

    // P0001 = el trigger rechazó un cambio de estado fuera del flujo.
    if (error.code == 'P0001') {
      return 'Ese cambio de estado no está permitido.';
    }
    
    // PGRST301 = el token de sesión venció o no es válido.
    if (error.code == 'PGRST301' ||
        error.message.toLowerCase().contains('jwt')) {
      return 'Tu sesión venció. Cierra sesión e inicia de nuevo.';
    }

    return 'Ocurrió un problema con el servidor. Inténtalo de nuevo.';
  }
}