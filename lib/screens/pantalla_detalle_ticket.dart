import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/foto_ticket.dart';
import 'package:techhelp/models/perfil_usuario.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/screens/pantalla_editar_ticket.dart';
import 'package:techhelp/services/servicio_fotos.dart';
import 'package:techhelp/services/servicio_perfiles.dart';
import 'package:techhelp/services/servicio_tickets.dart';
import 'package:techhelp/utils/constantes_app.dart';
import 'package:techhelp/utils/formato_fechas.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/textos_ticket.dart';
import 'package:techhelp/widgets/boton_principal.dart';
import 'package:techhelp/widgets/boton_tema.dart';
import 'package:techhelp/widgets/entrada_escalonada.dart';
import 'package:techhelp/widgets/esqueletos.dart';
import 'package:techhelp/widgets/estados_de_pantalla.dart';
import 'package:techhelp/widgets/etiqueta_estado.dart';
import 'package:techhelp/widgets/galeria_de_fotos.dart';
import 'package:techhelp/widgets/linea_de_tiempo_ticket.dart';
import 'package:techhelp/widgets/selector_de_fotos.dart';

/// Detalle de una solicitud. Lo ven los tres roles; los botones de acción
/// dependen del rol y del estado. La base de datos hace cumplir las reglas.
class PantallaDetalleTicket extends StatefulWidget {
  final String idDelTicket;
  final PerfilUsuario perfil;

  const PantallaDetalleTicket({
    super.key,
    required this.idDelTicket,
    required this.perfil,
  });

  @override
  State<PantallaDetalleTicket> createState() => _EstadoPantallaDetalleTicket();
}

class _EstadoPantallaDetalleTicket extends State<PantallaDetalleTicket> {
  Ticket? _ticket;
  String? _nombreDelSolicitante;
  String? _nombreDelTecnico;
  List<FotoTicket> _fotos = [];
  bool _fallaronLasFotos = false;

  bool _estaCargando = true;
  bool _estaActualizando = false;
  bool _estaProcesandoFoto = false;
  String? _mensajeDeErrorDeCarga;
  String? _mensajeDeErrorDeAccion;

  Timer? _temporizador;
  Duration? _tiempoRestante;

  bool get _esAdministrador => widget.perfil.rol == Roles.administrador;
  bool get _esTecnico => widget.perfil.rol == Roles.tecnico;
  bool get _esSolicitante => widget.perfil.rol == Roles.solicitante;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }

  /// Calcula el tiempo que le queda al técnico para liberar la solicitud
  /// y enciende o apaga el reloj según haga falta.
  void _revisarTemporizador() {
    final ticket = _ticket;

    final aplica =
        ticket != null &&
        _esTecnico &&
        ticket.asignadoA == widget.perfil.id &&
        (ticket.estado == EstadosTicket.asignado ||
            ticket.estado == EstadosTicket.enProceso);

    final restante = aplica
        ? ticket.tiempoRestanteParaLiberar(
            plazo: ReglasDeNegocio.plazoParaLiberar,
          )
        : null;

    _tiempoRestante = restante;

    if (restante == null) {
      _temporizador?.cancel();
      _temporizador = null;
      return;
    }

    _temporizador ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(_revisarTemporizador);
    });
  }

  Future<void> _cargarDatos() async {
    setState(() {
      _estaCargando = true;
      _mensajeDeErrorDeCarga = null;
      _mensajeDeErrorDeAccion = null;
    });

    try {
      final ticket = await ServicioTickets.obtenerTicketPorId(
        widget.idDelTicket,
      );

      final nombresPorId = await ServicioPerfiles.obtenerNombresPorId([
        ticket.creadoPor,
        if (ticket.asignadoA != null) ticket.asignadoA!,
      ]);

      // Las fotos son un dato de apoyo: si fallan, el detalle igual se muestra.
      var fotos = <FotoTicket>[];
      var fallaronLasFotos = false;
      try {
        fotos = await ServicioFotos.listarFotosDelTicket(ticket.id);
      } on ErrorFotos {
        fallaronLasFotos = true;
      }

      if (!mounted) return;

      setState(() {
        _ticket = ticket;
        _nombreDelSolicitante = nombresPorId[ticket.creadoPor];
        _nombreDelTecnico = ticket.asignadoA == null
            ? null
            : nombresPorId[ticket.asignadoA];
        _fotos = fotos;
        _fallaronLasFotos = fallaronLasFotos;
        _estaCargando = false;
        _revisarTemporizador();
      });
    } on ErrorTickets catch (error) {
      if (!mounted) return;
      setState(() {
        _mensajeDeErrorDeCarga = error.mensaje;
        _estaCargando = false;
      });
    }
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  // ---------------------------------------------------------------
  // Utilidades de diálogos
  // ---------------------------------------------------------------

  Future<bool> _confirmar({
    required String titulo,
    required String mensaje,
    required String textoDelBoton,
  }) async {
    final respuesta = await showDialog<bool>(
      context: context,
      builder: (contextoDelDialogo) => AlertDialog(
        title: Text(titulo),
        content: Text(mensaje),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contextoDelDialogo).pop(false),
            child: const Text('Volver'),
          ),
          TextButton(
            onPressed: () => Navigator.of(contextoDelDialogo).pop(true),
            child: Text(
              textoDelBoton,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    return respuesta == true;
  }

  Future<String?> _elegirOpcion({
    required String titulo,
    required Map<String, String> opciones,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (contextoDeLaHoja) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(contextoDeLaHoja).height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final opcion in opciones.entries)
                      ListTile(
                        title: Text(opcion.value),
                        onTap: () =>
                            Navigator.of(contextoDeLaHoja).pop(opcion.key),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------
  // Acciones
  // ---------------------------------------------------------------

  /// Ejecuta una acción y actualiza la pantalla con el resultado.
  Future<void> _ejecutarAccion(
    Future<Ticket> Function() accion, {
    String? mensajeDeExito,
  }) async {
    setState(() {
      _estaActualizando = true;
      _mensajeDeErrorDeAccion = null;
    });

    try {
      final ticketActualizado = await accion();

      final nombresPorId = await ServicioPerfiles.obtenerNombresPorId([
        if (ticketActualizado.asignadoA != null) ticketActualizado.asignadoA!,
      ]);

      if (!mounted) return;

      HapticFeedback.mediumImpact();
      setState(() {
        _ticket = ticketActualizado;
        _nombreDelTecnico = ticketActualizado.asignadoA == null
            ? null
            : nombresPorId[ticketActualizado.asignadoA];
        _estaActualizando = false;
        _revisarTemporizador();
      });

      _mostrarMensaje(
        mensajeDeExito ??
            'Listo: la solicitud ahora está '
                '"${TextosTicket.estado(ticketActualizado.estado)}".',
      );
    } on ErrorTickets catch (error) {
      if (!mounted) return;
      setState(() {
        _mensajeDeErrorDeAccion = error.mensaje;
        _estaActualizando = false;
      });
    }
  }

  Future<void> _tomarSolicitud() {
    return _ejecutarAccion(() => ServicioTickets.tomarTicket(_ticket!.id));
  }

  Future<void> _avanzarAlSiguienteEstado(String estadoNuevo) async {
    // "Resuelto" no se puede deshacer, así que se pide confirmación.
    if (estadoNuevo == EstadosTicket.resuelto) {
      final personaConfirmo = await _confirmar(
        titulo: '¿Marcar como resuelto?',
        mensaje:
            'Después de esto ya no podrás cambiar el estado de esta solicitud.',
        textoDelBoton: 'Sí, resolver',
      );
      if (!personaConfirmo || !mounted) return;
    }

    await _ejecutarAccion(
      () => ServicioTickets.cambiarEstado(
        idDelTicket: _ticket!.id,
        estadoActual: _ticket!.estado,
        estadoNuevo: estadoNuevo,
      ),
    );
  }

  Future<void> _liberarSolicitud() async {
    final confirmo = await _confirmar(
      titulo: '¿Liberar esta solicitud?',
      mensaje:
          'Volverá a la lista de solicitudes sin asignar para que '
          'la tome otro técnico.',
      textoDelBoton: 'Sí, liberar',
    );
    if (!confirmo || !mounted) return;

    await _ejecutarAccion(
      () => ServicioTickets.liberarTicket(_ticket!),
      mensajeDeExito: 'Solicitud liberada.',
    );
  }

  Future<void> _cancelarSolicitud() async {
    final confirmo = await _confirmar(
      titulo: '¿Cancelar esta solicitud?',
      mensaje: 'Quedará como "Cancelada" y ya no se atenderá.',
      textoDelBoton: 'Sí, cancelar',
    );
    if (!confirmo || !mounted) return;

    await _ejecutarAccion(
      () => ServicioTickets.cancelarTicket(_ticket!),
      mensajeDeExito: 'Solicitud cancelada.',
    );
  }

  Future<void> _editarSolicitud() async {
    final ticketActualizado = await Navigator.of(context).push<Ticket>(
      MaterialPageRoute(builder: (_) => PantallaEditarTicket(ticket: _ticket!)),
    );

    if (ticketActualizado == null || !mounted) return;

    setState(() => _ticket = ticketActualizado);
    _mostrarMensaje('Solicitud actualizada.');
  }

  // ---- Solo administrador ----

  Future<void> _reasignarSolicitud() async {
    setState(() {
      _estaActualizando = true;
      _mensajeDeErrorDeAccion = null;
    });

    final tecnicos = await ServicioPerfiles.listarTecnicosActivos();

    if (!mounted) return;
    setState(() => _estaActualizando = false);

    if (tecnicos == null) {
      _mostrarMensaje('No se pudo cargar la lista de técnicos.');
      return;
    }
    if (tecnicos.isEmpty) {
      _mostrarMensaje('No hay técnicos activos.');
      return;
    }

    final idElegido = await _elegirOpcion(
      titulo: 'Asignar a un técnico',
      opciones: {for (final t in tecnicos) t.id: t.nombreCompleto},
    );
    if (idElegido == null || !mounted) return;

    await _ejecutarAccion(
      () => ServicioTickets.reasignarTicket(
        ticket: _ticket!,
        idDelTecnico: idElegido,
      ),
      mensajeDeExito: 'Solicitud reasignada.',
    );
  }

  Future<void> _cambiarEstadoComoAdministrador() async {
    final opciones = Map<String, String>.of(TextosTicket.estadosVisibles)
      ..remove(_ticket!.estado);

    final estadoElegido = await _elegirOpcion(
      titulo: 'Cambiar estado a...',
      opciones: opciones,
    );
    if (estadoElegido == null || !mounted) return;

    await _ejecutarAccion(
      () => ServicioTickets.cambiarEstadoComoAdministrador(
        ticket: _ticket!,
        estadoNuevo: estadoElegido,
      ),
    );
  }

  Future<void> _eliminarSolicitud() async {
    final confirmo = await _confirmar(
      titulo: '¿Eliminar esta solicitud?',
      mensaje:
          'Dejará de verse para todos, excepto para el administrador. '
          'Podrás restaurarla después.',
      textoDelBoton: 'Sí, eliminar',
    );
    if (!confirmo || !mounted) return;

    await _ejecutarAccion(
      () => ServicioTickets.eliminarTicket(_ticket!.id),
      mensajeDeExito: 'Solicitud eliminada.',
    );
  }

  Future<void> _restaurarSolicitud() {
    return _ejecutarAccion(
      () => ServicioTickets.restaurarTicket(_ticket!.id),
      mensajeDeExito: 'Solicitud restaurada.',
    );
  }

  // ---------------------------------------------------------------
  // Fotos
  // ---------------------------------------------------------------

  bool _puedeCambiarFotos(Ticket ticket) {
    return _esSolicitante &&
        ticket.creadoPor == widget.perfil.id &&
        ticket.estado == EstadosTicket.pendiente &&
        !ticket.estaEliminado;
  }

  bool _puedeQuitarFotos(Ticket ticket) {
    return _puedeCambiarFotos(ticket) || _esAdministrador;
  }

  Future<void> _agregarFoto() async {
    final origen = await pedirOrigenDeFoto(context);
    if (origen == null || !mounted) return;

    try {
      final imagen = await ServicioFotos.elegirImagen(origen);
      if (imagen == null || !mounted) return;

      setState(() => _estaProcesandoFoto = true);

      await ServicioFotos.subirFoto(idDelTicket: _ticket!.id, imagen: imagen);

      final fotos = await ServicioFotos.listarFotosDelTicket(_ticket!.id);

      if (!mounted) return;

      HapticFeedback.mediumImpact();
      setState(() {
        _fotos = fotos;
        _estaProcesandoFoto = false;
      });
      _mostrarMensaje('Foto agregada.');
    } on ErrorFotos catch (error) {
      if (!mounted) return;
      setState(() => _estaProcesandoFoto = false);
      _mostrarMensaje(error.mensaje);
    }
  }

  Future<void> _quitarFoto(FotoTicket foto) async {
    final confirmo = await _confirmar(
      titulo: '¿Quitar esta foto?',
      mensaje: 'La foto se borrará de la solicitud.',
      textoDelBoton: 'Sí, quitar',
    );
    if (!confirmo || !mounted) return;

    setState(() => _estaProcesandoFoto = true);

    try {
      await ServicioFotos.eliminarFoto(foto.id);
      final fotos = await ServicioFotos.listarFotosDelTicket(_ticket!.id);

      if (!mounted) return;

      setState(() {
        _fotos = fotos;
        _estaProcesandoFoto = false;
      });
      _mostrarMensaje('Foto quitada.');
    } on ErrorFotos catch (error) {
      if (!mounted) return;
      setState(() => _estaProcesandoFoto = false);
      _mostrarMensaje(error.mensaje);
    }
  }

  // ---------------------------------------------------------------
  // Pantalla
  // ---------------------------------------------------------------

  List<PasoDeLinea> _construirPasosDelHistorial(Ticket ticket) {
    final fechaDeCreacion =
        '${_nombreDelSolicitante ?? 'Solicitante'} · '
        '${FormatoFechas.fechaYHora(ticket.creadoEn)}';

    if (ticket.estado == EstadosTicket.cancelado) {
      return [
        PasoDeLinea(
          titulo: 'Creada',
          detalle: fechaDeCreacion,
          completado: true,
        ),
        PasoDeLinea(
          titulo: 'Cancelada',
          detalle: FormatoFechas.fechaYHora(ticket.actualizadoEn),
          completado: true,
        ),
      ];
    }

    final tieneTecnico = ticket.asignadoA != null;
    final estaResuelto = ticket.estado == EstadosTicket.resuelto;
    final llegoAEnProceso =
        ticket.estado == EstadosTicket.enProceso || estaResuelto;

    return [
      PasoDeLinea(titulo: 'Creada', detalle: fechaDeCreacion, completado: true),
      PasoDeLinea(
        titulo: 'Aceptada por un técnico',
        detalle: tieneTecnico
            ? (_nombreDelTecnico ?? 'Sin información')
            : 'Esperando técnico',
        completado: tieneTecnico,
      ),
      PasoDeLinea(titulo: 'En proceso', completado: llegoAEnProceso),
      PasoDeLinea(
        titulo: 'Resuelta',
        detalle: estaResuelto
            ? FormatoFechas.fechaYHora(ticket.actualizadoEn)
            : null,
        completado: estaResuelto,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final ocupado = _estaCargando || _estaActualizando || _estaProcesandoFoto;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle'),
        actions: [
          const BotonTema(),
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: ocupado ? null : _cargarDatos,
          ),
        ],
      ),
      body: SafeArea(child: _construirCuerpo()),
    );
  }

  Widget _construirCuerpo() {
    if (_estaCargando) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CajaEsqueleto(alto: 28, ancho: 240),
            SizedBox(height: 12),
            CajaEsqueleto(alto: 24, ancho: 90, radio: 99),
            SizedBox(height: 20),
            TarjetaEsqueleto(),
            SizedBox(height: 12),
            TarjetaEsqueleto(),
          ],
        ),
      );
    }

    final ticket = _ticket;

    if (_mensajeDeErrorDeCarga != null || ticket == null) {
      return EstadoDeError(
        mensaje:
            _mensajeDeErrorDeCarga ??
            'No se pudo cargar la solicitud. Inténtalo de nuevo.',
        alReintentar: _cargarDatos,
      );
    }

    final colores = context.coloresTechhelp;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (ticket.estaEliminado) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colores.cancelado.fondo,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Solicitud archivada. Solo visible para administración.',
              style: TextStyle(
                color: colores.cancelado.texto,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        EntradaEscalonada(
          posicion: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ticket.titulo,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 10),
              EtiquetaEstado(estado: ticket.estado),
            ],
          ),
        ),
        const SizedBox(height: 20),
        EntradaEscalonada(
          posicion: 1,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _FilaDeDato(
                etiqueta: 'Descripción',
                valor: ticket.descripcion,
                colorDeLaEtiqueta: colores.textoSecundario,
              ),
            ),
          ),
        ),
        ..._construirTarjetaDeFotos(ticket),
        const SizedBox(height: 12),
        EntradaEscalonada(
          posicion: 3,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _FilaDeDato(
                    etiqueta: 'Categoría',
                    valor: TextosTicket.categoria(ticket.categoria),
                    colorDeLaEtiqueta: colores.textoSecundario,
                  ),
                  _FilaDeDato(
                    etiqueta: 'Prioridad',
                    valor: TextosTicket.prioridad(ticket.prioridad),
                    colorDeLaEtiqueta: colores.textoSecundario,
                  ),
                  _FilaDeDato(
                    etiqueta: 'Ubicación',
                    valor: ticket.ubicacion,
                    colorDeLaEtiqueta: colores.textoSecundario,
                    esLaUltima: true,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        EntradaEscalonada(
          posicion: 4,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Historial',
                    style: TextStyle(
                      fontSize: 13,
                      color: colores.textoSecundario,
                    ),
                  ),
                  const SizedBox(height: 12),
                  LineaDeTiempoTicket(
                    pasos: _construirPasosDelHistorial(ticket),
                  ),
                ],
              ),
            ),
          ),
        ),
        ..._construirAccionesDelSolicitante(ticket),
        ..._construirAccionesDelTecnico(ticket),
        ..._construirAccionesDelAdministrador(ticket),
      ],
    );
  }

  /// Tarjeta de fotos: solo aparece si hay fotos o si se pueden agregar.
  List<Widget> _construirTarjetaDeFotos(Ticket ticket) {
    final puedeAgregar = _puedeCambiarFotos(ticket);

    if (_fotos.isEmpty && !puedeAgregar && !_fallaronLasFotos) return [];

    final colores = context.coloresTechhelp;

    return [
      const SizedBox(height: 12),
      EntradaEscalonada(
        posicion: 2,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fotos (${_fotos.length}/${ServicioFotos.maximoDeFotos})',
                  style: TextStyle(
                    fontSize: 13,
                    color: colores.textoSecundario,
                  ),
                ),
                const SizedBox(height: 12),
                if (_fallaronLasFotos)
                  Text(
                    'No se pudieron cargar las fotos. Actualiza la pantalla.',
                    style: TextStyle(color: colores.textoSecundario),
                  )
                else
                  GaleriaDeFotos(
                    fotos: _fotos,
                    maximo: ServicioFotos.maximoDeFotos,
                    puedeAgregar: puedeAgregar,
                    puedeQuitar: _puedeQuitarFotos(ticket),
                    estaOcupada: _estaProcesandoFoto,
                    alAgregar: _agregarFoto,
                    alQuitar: _quitarFoto,
                  ),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  Widget _tarjetaDeAcciones({
    required String titulo,
    required List<Widget> hijos,
  }) {
    final colorDelError = Theme.of(context).colorScheme.error;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: EntradaEscalonada(
        posicion: 5,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  titulo.toUpperCase(),
                  style: EstiloHud.etiqueta(
                    context.coloresTechhelp.textoSecundario,
                  ),
                ),
                const SizedBox(height: 12),
                if (_mensajeDeErrorDeAccion != null) ...[
                  Text(
                    _mensajeDeErrorDeAccion!,
                    style: TextStyle(
                      color: colorDelError,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                ...hijos,
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Botón secundario (con espacio debajo) para las acciones de las tarjetas.
  Widget _botonSecundario(String texto, VoidCallback? alPresionar) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: OutlinedButton(
        onPressed: _estaActualizando ? null : alPresionar,
        child: Text(texto),
      ),
    );
  }

  // ---- Solicitante: editar y cancelar mientras esté pendiente ----
  List<Widget> _construirAccionesDelSolicitante(Ticket ticket) {
    final puedeActuar =
        _esSolicitante &&
        ticket.creadoPor == widget.perfil.id &&
        ticket.estado == EstadosTicket.pendiente &&
        !ticket.estaEliminado;

    if (!puedeActuar) return [];

    return [
      _tarjetaDeAcciones(
        titulo: 'Acciones',
        hijos: [
          BotonPrincipal(
            texto: 'Editar solicitud',
            icono: Icons.edit_outlined,
            alPresionar: _estaActualizando ? null : _editarSolicitud,
          ),
          _botonSecundario('Cancelar solicitud', _cancelarSolicitud),
        ],
      ),
    ];
  }

  // ---- Técnico: tomar, avanzar y liberar ----
  List<Widget> _construirAccionesDelTecnico(Ticket ticket) {
    if (!_esTecnico || ticket.estaEliminado) return [];

    final puedeTomarla =
        ticket.estado == EstadosTicket.pendiente && ticket.asignadoA == null;

    final esElTecnicoResponsable = ticket.asignadoA == widget.perfil.id;
    final estadoSiguiente = TextosTicket.estadoSiguiente(ticket.estado);
    final puedeAvanzar = esElTecnicoResponsable && estadoSiguiente != null;
    final puedeLiberar = _tiempoRestante != null;

    if (!puedeTomarla && !puedeAvanzar && !puedeLiberar) return [];

    return [
      _tarjetaDeAcciones(
        titulo: 'Gestión del caso',
        hijos: [
          if (puedeTomarla || puedeAvanzar)
            BotonPrincipal(
              texto: puedeTomarla
                  ? 'Tomar esta solicitud'
                  : TextosTicket.textoDelBotonParaAvanzarA(estadoSiguiente!),
              estaCargando: _estaActualizando,
              alPresionar: puedeTomarla
                  ? _tomarSolicitud
                  : () => _avanzarAlSiguienteEstado(estadoSiguiente!),
            ),
          if (puedeLiberar) ...[
            const SizedBox(height: 12),
            Text(
              'Puedes liberarla durante ${_formatearTiempo(_tiempoRestante!)}.',
              style: TextStyle(color: context.coloresTechhelp.textoSecundario),
            ),
            _botonSecundario('Liberar solicitud', _liberarSolicitud),
          ],
        ],
      ),
    ];
  }

  // ---- Administrador: administración completa ----
  List<Widget> _construirAccionesDelAdministrador(Ticket ticket) {
    if (!_esAdministrador) return [];

    final esDeAtencion =
        ticket.estado == EstadosTicket.pendiente ||
        ticket.estado == EstadosTicket.asignado ||
        ticket.estado == EstadosTicket.enProceso;

    return [
      _tarjetaDeAcciones(
        titulo: 'Control del caso',
        hijos: [
          if (ticket.estaEliminado)
            BotonPrincipal(
              texto: 'Restaurar solicitud',
              icono: Icons.restore,
              estaCargando: _estaActualizando,
              alPresionar: _restaurarSolicitud,
            )
          else ...[
            BotonPrincipal(
              texto: 'Editar datos',
              icono: Icons.edit_outlined,
              alPresionar: _estaActualizando ? null : _editarSolicitud,
            ),
            if (esDeAtencion)
              _botonSecundario(
                'Asignar / reasignar técnico',
                _reasignarSolicitud,
              ),
            _botonSecundario('Cambiar estado', _cambiarEstadoComoAdministrador),
            if (esDeAtencion)
              _botonSecundario('Cancelar solicitud', _cancelarSolicitud),
            _botonSecundario('Eliminar solicitud', _eliminarSolicitud),
          ],
        ],
      ),
    ];
  }

  String _formatearTiempo(Duration tiempo) {
    final minutos = tiempo.inMinutes.toString().padLeft(2, '0');
    final segundos = (tiempo.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutos:$segundos';
  }
}

/// Una línea con una etiqueta pequeña y su valor debajo.
class _FilaDeDato extends StatelessWidget {
  final String etiqueta;
  final String valor;
  final Color colorDeLaEtiqueta;
  final bool esLaUltima;

  const _FilaDeDato({
    required this.etiqueta,
    required this.valor,
    required this.colorDeLaEtiqueta,
    this.esLaUltima = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: esLaUltima ? 0 : 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            etiqueta,
            style: TextStyle(fontSize: 13, color: colorDeLaEtiqueta),
          ),
          const SizedBox(height: 2),
          Text(valor, style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }
}
