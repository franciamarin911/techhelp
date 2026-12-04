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

/// Crear, consultar, editar y atender solicitudes de soporte técnico.
class ServicioTickets {
  ServicioTickets._();

  static const String _mensajeSinConexion =
      'No se pudo conectar. Revisa tu internet e inténtalo de nuevo.';

  static const String _mensajeSesionInactiva =
      'Tu sesión no está activa. Inicia sesión de nuevo.';

  static const String _mensajeCambioDeEstado =
      'La solicitud cambió mientras la mirabas. '
      'Actualiza la pantalla e inténtalo de nuevo.';

  // ---------------------------------------------------------------
  // SOLICITANTE
  // ---------------------------------------------------------------

  /// Guarda una solicitud nueva a nombre de la persona con la sesión abierta
  /// y devuelve su identificador.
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

    return _consultarLista(
      () => ServicioSupabase.cliente
          .from('tickets')
          .select()
          .eq('creado_por', idDelUsuario)
          .order('creado_en', ascending: false),
    );
  }

  /// Edita los datos de una solicitud. El solicitante solo puede hacerlo
  /// mientras esté pendiente; el administrador, siempre.
  static Future<Ticket> editarTicket({
    required String idDelTicket,
    required String titulo,
    required String descripcion,
    required String categoria,
    required String prioridad,
    required String ubicacion,
  }) {
    return _actualizarTicket(
      idDelTicket: idDelTicket,
      valores: {
        'titulo': titulo.trim(),
        'descripcion': descripcion.trim(),
        'categoria': categoria,
        'prioridad': prioridad,
        'ubicacion': ubicacion.trim(),
      },
      mensajeSiNoCambio:
          'No se pudo editar: la solicitud ya no está pendiente.',
    );
  }

  /// Cancela una solicitud (solicitante dueño si está pendiente, o administrador).
  static Future<Ticket> cancelarTicket(Ticket ticket) {
    return _actualizarTicket(
      idDelTicket: ticket.id,
      valores: {'estado': EstadosTicket.cancelado},
      estadoEsperado: ticket.estado,
      mensajeSiNoCambio: _mensajeCambioDeEstado,
    );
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

    return _consultarLista(
      () => ServicioSupabase.cliente
          .from('tickets')
          .select()
          .eq('estado', EstadosTicket.pendiente)
          .isFilter('asignado_a', null)
          .order('creado_en', ascending: true),
    );
  }

  /// Solicitudes que el técnico con la sesión abierta tiene a su cargo.
  static Future<List<Ticket>> listarTicketsAsignadosAMi() async {
    final idDelUsuario = _obtenerIdDelUsuarioActual();

    return _consultarLista(
      () => ServicioSupabase.cliente
          .from('tickets')
          .select()
          .eq('asignado_a', idDelUsuario)
          .order('actualizado_en', ascending: false),
    );
  }

  /// El técnico se asigna una solicitud pendiente.
  /// La condición "sigue pendiente y sin técnico" evita pisar a otro técnico.
  static Future<Ticket> tomarTicket(String idDelTicket) {
    final idDelUsuario = _obtenerIdDelUsuarioActual();

    return _actualizarTicket(
      idDelTicket: idDelTicket,
      valores: {
        'estado': EstadosTicket.asignado,
        'asignado_a': idDelUsuario,
      },
      estadoEsperado: EstadosTicket.pendiente,
      soloSiNoTieneTecnico: true,
      mensajeSiNoCambio:
          'Esta solicitud ya fue tomada por otra persona. '
          'Actualiza la pantalla.',
    );
  }

  /// El técnico responsable cambia el estado de su solicitud.
  static Future<Ticket> cambiarEstado({
    required String idDelTicket,
    required String estadoActual,
    required String estadoNuevo,
  }) {
    final idDelUsuario = _obtenerIdDelUsuarioActual();

    return _actualizarTicket(
      idDelTicket: idDelTicket,
      valores: {'estado': estadoNuevo},
      estadoEsperado: estadoActual,
      tecnicoEsperado: idDelUsuario,
      mensajeSiNoCambio: _mensajeCambioDeEstado,
    );
  }

  /// El técnico libera una solicitud que aceptó (dentro del plazo).
  /// La base de datos decide si el plazo sigue vigente.
  static Future<Ticket> liberarTicket(Ticket ticket) {
    final idDelUsuario = _obtenerIdDelUsuarioActual();

    return _actualizarTicket(
      idDelTicket: ticket.id,
      valores: {'estado': EstadosTicket.pendiente, 'asignado_a': null},
      estadoEsperado: ticket.estado,
      tecnicoEsperado: idDelUsuario,
      mensajeSiNoCambio: _mensajeCambioDeEstado,
    );
  }

  // ---------------------------------------------------------------
  // ADMINISTRADOR
  // ---------------------------------------------------------------

  /// Todas las solicitudes del sistema (incluidas las eliminadas),
  /// de la más reciente a la más antigua.
  static Future<List<Ticket>> listarTodosLosTickets() async {
    _obtenerIdDelUsuarioActual();

    return _consultarLista(
      () => ServicioSupabase.cliente
          .from('tickets')
          .select()
          .order('creado_en', ascending: false),
    );
  }

  /// Asigna la solicitud a un técnico. Si estaba pendiente, pasa a "asignado".
  static Future<Ticket> reasignarTicket({
    required Ticket ticket,
    required String idDelTecnico,
  }) {
    final estadoNuevo = ticket.estado == EstadosTicket.pendiente
        ? EstadosTicket.asignado
        : ticket.estado;

    return _actualizarTicket(
      idDelTicket: ticket.id,
      valores: {'asignado_a': idDelTecnico, 'estado': estadoNuevo},
      estadoEsperado: ticket.estado,
      mensajeSiNoCambio: _mensajeCambioDeEstado,
    );
  }

  /// El administrador fija el estado de una solicitud.
  /// "Pendiente" quita al técnico; los demás estados de atención lo exigen.
  static Future<Ticket> cambiarEstadoComoAdministrador({
    required Ticket ticket,
    required String estadoNuevo,
  }) {
    final Map<String, dynamic> valores;

    switch (estadoNuevo) {
      case EstadosTicket.pendiente:
        valores = {'estado': EstadosTicket.pendiente, 'asignado_a': null};
      case EstadosTicket.cancelado:
        valores = {'estado': EstadosTicket.cancelado};
      default:
        if (ticket.asignadoA == null) {
          throw const ErrorTickets(
            'Primero asigna un técnico a esta solicitud.',
          );
        }
        valores = {'estado': estadoNuevo};
    }

    return _actualizarTicket(
      idDelTicket: ticket.id,
      valores: valores,
      estadoEsperado: ticket.estado,
      mensajeSiNoCambio: _mensajeCambioDeEstado,
    );
  }

  /// Borrado lógico: la solicitud queda oculta, pero se puede restaurar.
  static Future<Ticket> eliminarTicket(String idDelTicket) {
    return _actualizarTicket(
      idDelTicket: idDelTicket,
      valores: {'eliminado_en': DateTime.now().toUtc().toIso8601String()},
      mensajeSiNoCambio: 'No se pudo eliminar la solicitud.',
    );
  }

  static Future<Ticket> restaurarTicket(String idDelTicket) {
    return _actualizarTicket(
      idDelTicket: idDelTicket,
      valores: {'eliminado_en': null},
      mensajeSiNoCambio: 'No se pudo restaurar la solicitud.',
    );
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

  static Future<List<Ticket>> _consultarLista(
    Future<List<Map<String, dynamic>>> Function() consulta,
  ) async {
    try {
      final filas = await consulta();
      return filas.map((fila) => Ticket.desdeMapa(fila)).toList();
    } on PostgrestException catch (error) {
      throw ErrorTickets(_traducirErrorDeLaBaseDeDatos(error));
    } catch (_) {
      throw const ErrorTickets(_mensajeSinConexion);
    }
  }

  /// Actualiza una solicitud con condiciones opcionales para no pisar
  /// cambios hechos por otra persona un instante antes.
  static Future<Ticket> _actualizarTicket({
    required String idDelTicket,
    required Map<String, dynamic> valores,
    required String mensajeSiNoCambio,
    String? estadoEsperado,
    String? tecnicoEsperado,
    bool soloSiNoTieneTecnico = false,
  }) async {
    _obtenerIdDelUsuarioActual();

    try {
      var consulta = ServicioSupabase.cliente
          .from('tickets')
          .update(valores)
          .eq('id', idDelTicket);

      if (estadoEsperado != null) {
        consulta = consulta.eq('estado', estadoEsperado);
      }
      if (tecnicoEsperado != null) {
        consulta = consulta.eq('asignado_a', tecnicoEsperado);
      }
      if (soloSiNoTieneTecnico) {
        consulta = consulta.isFilter('asignado_a', null);
      }

      final filasActualizadas = await consulta.select();

      if (filasActualizadas.isEmpty) {
        throw ErrorTickets(mensajeSiNoCambio);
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

  static String _traducirErrorDeLaBaseDeDatos(PostgrestException error) {
    // 42501 = la seguridad (RLS) no permite la acción.
    if (error.code == '42501') {
      return 'No tienes permiso para realizar esta acción.';
    }

    // P0001 = una regla de la base de datos rechazó el cambio. Esos mensajes
    // ya están escritos en español para la persona.
    if (error.code == 'P0001' && error.message.isNotEmpty) {
      return error.message;
    }

    // 23514 = algún dato no cumple las reglas de la tabla.
    if (error.code == '23514') {
      return 'Algún dato no cumple las reglas permitidas. '
          'Revisa lo que escribiste.';
    }

    // PGRST301 = el token de sesión venció o no es válido.
    if (error.code == 'PGRST301' ||
        error.message.toLowerCase().contains('jwt')) {
      return 'Tu sesión venció. Cierra sesión e inicia de nuevo.';
    }

    return 'Ocurrió un problema con el servidor. Inténtalo de nuevo.';
  }
}