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
import 'package:techhelp/widgets/boton_de_accion.dart';
import 'package:techhelp/widgets/boton_tema.dart';
import 'package:techhelp/widgets/entrada_escalonada.dart';
import 'package:techhelp/widgets/esqueletos.dart';
import 'package:techhelp/widgets/estados_de_pantalla.dart';
import 'package:techhelp/widgets/etiqueta_eliminada.dart';
import 'package:techhelp/widgets/etiqueta_estado.dart';
import 'package:techhelp/widgets/galeria_de_fotos.dart';
import 'package:techhelp/widgets/linea_de_tiempo_ticket.dart';

/// Detalle de una solicitud. Lo ven los tres roles; los botones de acción
/// dependen del rol y del estado. La base de datos hace cumplir las reglas.
/// Las fotos solo se miran aquí: se agregan o quitan desde "Editar".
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

    final aplica = ticket != null &&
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
        _nombreDelTecnico =
            ticket.asignadoA == null ? null : nombresPorId[ticket.asignadoA];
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

  /// Vuelve a pedir solo las fotos (después de editar).
  Future<void> _recargarFotos() async {
    final ticket = _ticket;
    if (ticket == null) return;

    try {
      final fotos = await ServicioFotos.listarFotosDelTicket(ticket.id);
      if (!mounted) return;
      setState(() {
        _fotos = fotos;
        _fallaronLasFotos = false;
      });
    } on ErrorFotos {
      // Se queda como estaba.
    }
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  // ---------------------------------------------------------------
  // Utilidades de diálogos
  // ---------------------------------------------------------------

  Future<bool> _confirmar({
    required String titulo,
    required String mensaje,
    required String textoDelBoton,
    TipoDeAccion tipo = TipoDeAccion.principal,
  }) async {
    final respuesta = await showDialog<bool>(
      context: context,
      builder: (contextoDelDialogo) {
        final color = BotonDeAccion.colorDe(contextoDelDialogo, tipo);

        return AlertDialog(
          title: Text(titulo),
          content: Text(mensaje),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(contextoDelDialogo).pop(false),
              child: const Text('Volver'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 44),
                backgroundColor: color,
                foregroundColor: BotonDeAccion.textoSobre(color),
              ),
              onPressed: () => Navigator.of(contextoDelDialogo).pop(true),
              child: Text(textoDelBoton),
            ),
          ],
        );
      },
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
        tipo: TipoDeAccion.exito,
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
      mensaje: 'Volverá a la lista de solicitudes sin asignar para que '
          'la tome otro técnico.',
      textoDelBoton: 'Sí, liberar',
      tipo: TipoDeAccion.aviso,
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
      tipo: TipoDeAccion.peligro,
    );
    if (!confirmo || !mounted) return;

    await _ejecutarAccion(
      () => ServicioTickets.cancelarTicket(_ticket!),
      mensajeDeExito: 'Solicitud cancelada.',
    );
  }

  Future<void> _editarSolicitud() async {
    final ticket = _ticket!;

    final ticketActualizado = await Navigator.of(context).push<Ticket>(
      MaterialPageRoute(
        builder: (_) => PantallaEditarTicket(
          ticket: ticket,
          puedeAgregarFotos: _puedeCambiarFotos(ticket),
          puedeQuitarFotos: _puedeQuitarFotos(ticket),
        ),
      ),
    );

    if (!mounted) return;

    // Las fotos pudieron cambiar aunque no se guardaran los textos.
    await _recargarFotos();
    if (!mounted) return;

    if (ticketActualizado != null) {
      setState(() => _ticket = ticketActualizado);
      _mostrarMensaje('Solicitud actualizada.');
    }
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
      mensaje: 'Dejará de verse para todos, excepto para el administrador. '
          'Podrás restaurarla después.',
      textoDelBoton: 'Sí, eliminar',
      tipo: TipoDeAccion.peligro,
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
  // Permisos de fotos (se usan al abrir "Editar")
  // ---------------------------------------------------------------

  bool _puedeCambiarFotos(Ticket ticket) {
    return _esSolicitante &&
        ticket.creadoPor == widget.perfil.id &&
        ticket.estado == EstadosTicket.pendiente &&
        !ticket.estaEliminado;
  }

  bool _puedeQuitarFotos(Ticket ticket) {
    return _puedeCambiarFotos(ticket) ||
        (_esAdministrador && !ticket.estaEliminado);
  }

  // ---------------------------------------------------------------
  // Pantalla
  // ---------------------------------------------------------------

  List<PasoDeLinea> _construirPasosDelHistorial(Ticket ticket) {
    final fechaDeCreacion = '${_nombreDelSolicitante ?? 'Solicitante'} · '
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
      PasoDeLinea(
        titulo: 'Creada',
        detalle: fechaDeCreacion,
        completado: true,
      ),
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
    final ocupado = _estaCargando || _estaActualizando;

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
        mensaje: _mensajeDeErrorDeCarga ??
            'No se pudo cargar la solicitud. Inténtalo de nuevo.',
        alReintentar: _cargarDatos,
      );
    }

    final colores = context.coloresTechhelp;
    final colorDelError = Theme.of(context).colorScheme.error;

    final encabezado = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (ticket.estaEliminado) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colorDelError.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colorDelError.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                const EtiquetaEliminada(),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Solo visible para administración.',
                    style: TextStyle(color: colores.textoSecundario),
                  ),
                ),
              ],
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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  EtiquetaEstado(estado: ticket.estado),
                  if (ticket.estaEliminado) const EtiquetaEliminada(),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    final columnaIzquierda = <Widget>[
      EntradaEscalonada(
        posicion: 1,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _FilaDeDato(
              etiqueta: 'Descripción',
              valor: ticket.descripcion,
              colorDeLaEtiqueta: colores.textoSecundario,
              esLaUltima: true,
            ),
          ),
        ),
      ),
      ..._construirTarjetaDeFotos(ticket),
    ];

    final columnaDerecha = <Widget>[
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
                  'HISTORIAL',
                  style: EstiloHud.etiqueta(colores.textoSecundario),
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
    ];

    return LayoutBuilder(
      builder: (contexto, restricciones) {
        final dosPaneles = restricciones.maxWidth >= 700;

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            encabezado,
            const SizedBox(height: 20),
            if (dosPaneles)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Column(children: columnaIzquierda)),
                  const SizedBox(width: 16),
                  Expanded(child: Column(children: columnaDerecha)),
                ],
              )
            else ...[
              ...columnaIzquierda,
              const SizedBox(height: 12),
              ...columnaDerecha,
            ],
          ],
        );
      },
    );
  }

  /// Tarjeta de fotos (solo para mirar). Aparece si hay fotos o si la
  /// persona puede agregarlas desde "Editar".
  List<Widget> _construirTarjetaDeFotos(Ticket ticket) {
    final podriaAgregar = _puedeCambiarFotos(ticket);

    if (_fotos.isEmpty && !podriaAgregar && !_fallaronLasFotos) return [];

    final colores = context.coloresTechhelp;

    Widget contenido;
    if (_fallaronLasFotos) {
      contenido = Text(
        'No se pudieron cargar las fotos. Actualiza la pantalla.',
        style: TextStyle(color: colores.textoSecundario),
      );
    } else if (_fotos.isEmpty) {
      contenido = Text(
        'Sin fotos. Puedes agregarlas desde "Editar solicitud".',
        style: TextStyle(color: colores.textoSecundario),
      );
    } else {
      contenido = CarruselDeFotos(fotos: _fotos);
    }

    return [
      const SizedBox(height: 12),
      EntradaEscalonada(
        posicion: 2,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'FOTOS (${_fotos.length}/${ServicioFotos.maximoDeFotos})',
                  style: EstiloHud.etiqueta(colores.textoSecundario),
                ),
                const SizedBox(height: 12),
                contenido,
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

  /// Botón de acción de color, con espacio arriba para separarlo del anterior.
  Widget _boton({
    required String texto,
    required IconData icono,
    required TipoDeAccion tipo,
    required VoidCallback? alPresionar,
    bool solido = false,
    bool cargando = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: BotonDeAccion(
        texto: texto,
        icono: icono,
        tipo: tipo,
        solido: solido,
        estaCargando: cargando,
        alPresionar: _estaActualizando ? null : alPresionar,
      ),
    );
  }

  // ---- Solicitante: editar y cancelar mientras esté pendiente ----
  List<Widget> _construirAccionesDelSolicitante(Ticket ticket) {
    final puedeActuar = _esSolicitante &&
        ticket.creadoPor == widget.perfil.id &&
        ticket.estado == EstadosTicket.pendiente &&
        !ticket.estaEliminado;

    if (!puedeActuar) return [];

    return [
      _tarjetaDeAcciones(
        titulo: 'Acciones',
        hijos: [
          _boton(
            texto: 'Editar solicitud y fotos',
            icono: Icons.edit_outlined,
            tipo: TipoDeAccion.principal,
            solido: true,
            alPresionar: _editarSolicitud,
          ),
          _boton(
            texto: 'Cancelar solicitud',
            icono: Icons.cancel_outlined,
            tipo: TipoDeAccion.peligro,
            alPresionar: _cancelarSolicitud,
          ),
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

    final avanzaAResuelto = estadoSiguiente == EstadosTicket.resuelto;

    return [
      _tarjetaDeAcciones(
        titulo: 'Gestión del caso',
        hijos: [
          if (puedeTomarla)
            _boton(
              texto: 'Tomar esta solicitud',
              icono: Icons.pan_tool_alt_outlined,
              tipo: TipoDeAccion.exito,
              solido: true,
              cargando: _estaActualizando,
              alPresionar: _tomarSolicitud,
            )
          else if (puedeAvanzar)
            _boton(
              texto: TextosTicket.textoDelBotonParaAvanzarA(estadoSiguiente),
              icono: avanzaAResuelto
                  ? Icons.check_circle_outline
                  : Icons.play_arrow_rounded,
              tipo: avanzaAResuelto
                  ? TipoDeAccion.exito
                  : TipoDeAccion.especial,
              solido: true,
              cargando: _estaActualizando,
              alPresionar: () => _avanzarAlSiguienteEstado(estadoSiguiente),
            ),
          if (puedeLiberar) ...[
            const SizedBox(height: 12),
            Text(
              'Puedes liberarla durante ${_formatearTiempo(_tiempoRestante!)}.',
              style: TextStyle(color: context.coloresTechhelp.textoSecundario),
            ),
            _boton(
              texto: 'Liberar solicitud',
              icono: Icons.undo_rounded,
              tipo: TipoDeAccion.aviso,
              alPresionar: _liberarSolicitud,
            ),
          ],
        ],
      ),
    ];
  }

  // ---- Administrador: administración completa ----
  List<Widget> _construirAccionesDelAdministrador(Ticket ticket) {
    if (!_esAdministrador) return [];

    final esDeAtencion = ticket.estado == EstadosTicket.pendiente ||
        ticket.estado == EstadosTicket.asignado ||
        ticket.estado == EstadosTicket.enProceso;

    return [
      _tarjetaDeAcciones(
        titulo: 'Control del caso',
        hijos: [
          if (ticket.estaEliminado)
            _boton(
              texto: 'Restaurar solicitud',
              icono: Icons.restore,
              tipo: TipoDeAccion.exito,
              solido: true,
              cargando: _estaActualizando,
              alPresionar: _restaurarSolicitud,
            )
          else ...[
            _boton(
              texto: 'Editar datos y fotos',
              icono: Icons.edit_outlined,
              tipo: TipoDeAccion.principal,
              solido: true,
              alPresionar: _editarSolicitud,
            ),
            if (esDeAtencion)
              _boton(
                texto: 'Asignar / reasignar técnico',
                icono: Icons.person_add_alt_1_outlined,
                tipo: TipoDeAccion.especial,
                alPresionar: _reasignarSolicitud,
              ),
            _boton(
              texto: 'Cambiar estado',
              icono: Icons.swap_horiz,
              tipo: TipoDeAccion.aviso,
              alPresionar: _cambiarEstadoComoAdministrador,
            ),
            if (esDeAtencion)
              _boton(
                texto: 'Cancelar solicitud',
                icono: Icons.cancel_outlined,
                tipo: TipoDeAccion.peligro,
                alPresionar: _cancelarSolicitud,
              ),
            _boton(
              texto: 'Eliminar solicitud',
              icono: Icons.delete_outline,
              tipo: TipoDeAccion.peligro,
              solido: true,
              alPresionar: _eliminarSolicitud,
            ),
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