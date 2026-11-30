import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/perfil_usuario.dart';
import 'package:techhelp/models/ticket.dart';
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
import 'package:techhelp/widgets/linea_de_tiempo_ticket.dart';

/// Detalle de una solicitud. Lo ven los tres roles, pero solo el técnico
/// responsable (o el que puede tomarla) ve los botones de acción.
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

  bool _estaCargando = true;
  bool _estaActualizando = false;
  String? _mensajeDeErrorDeCarga;
  String? _mensajeDeErrorDeAccion;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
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

      if (!mounted) return;

      setState(() {
        _ticket = ticket;
        _nombreDelSolicitante = nombresPorId[ticket.creadoPor];
        _nombreDelTecnico =
            ticket.asignadoA == null ? null : nombresPorId[ticket.asignadoA];
        _estaCargando = false;
      });
    } on ErrorTickets catch (error) {
      if (!mounted) return;
      setState(() {
        _mensajeDeErrorDeCarga = error.mensaje;
        _estaCargando = false;
      });
    }
  }

  /// Ejecuta una acción del técnico y actualiza la pantalla con el resultado.
  Future<void> _ejecutarAccion(Future<Ticket> Function() accion) async {
    setState(() {
      _estaActualizando = true;
      _mensajeDeErrorDeAccion = null;
    });

    try {
      final ticketActualizado = await accion();

      if (!mounted) return;

      HapticFeedback.mediumImpact();
      setState(() {
        _ticket = ticketActualizado;
        if (ticketActualizado.asignadoA == widget.perfil.id) {
          _nombreDelTecnico = widget.perfil.nombreCompleto;
        }
        _estaActualizando = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Listo: la solicitud ahora está '
            '"${TextosTicket.estado(ticketActualizado.estado)}".',
          ),
        ),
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
      final personaConfirmo = await _confirmarMarcarComoResuelto();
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

  Future<bool> _confirmarMarcarComoResuelto() async {
    final respuesta = await showDialog<bool>(
      context: context,
      builder: (contextoDelDialogo) => AlertDialog(
        title: const Text('¿Marcar como resuelto?'),
        content: const Text(
          'Después de esto ya no podrás cambiar el estado de esta solicitud.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contextoDelDialogo).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(contextoDelDialogo).pop(true),
            child: const Text(
              'Sí, resolver',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    return respuesta == true;
  }

  List<PasoDeLinea> _construirPasosDelHistorial(Ticket ticket) {
    final tieneTecnico = ticket.asignadoA != null;
    final estaResuelto = ticket.estado == EstadosTicket.resuelto;
    final llegoAEnProceso =
        ticket.estado == EstadosTicket.enProceso || estaResuelto;

    return [
      PasoDeLinea(
        titulo: 'Creada',
        detalle: '${_nombreDelSolicitante ?? 'Solicitante'} · '
            '${FormatoFechas.fechaYHora(ticket.creadoEn)}',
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle'),
        actions: [
          const BotonTema(),
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed:
                (_estaCargando || _estaActualizando) ? null : _cargarDatos,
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

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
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
        const SizedBox(height: 12),
        EntradaEscalonada(
          posicion: 2,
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
          posicion: 3,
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
                  LineaDeTiempoTicket(pasos: _construirPasosDelHistorial(ticket)),
                ],
              ),
            ),
          ),
        ),
        ..._construirZonaDeAcciones(ticket),
      ],
    );
  }

  /// Los botones de acción solo existen para el rol técnico.
  List<Widget> _construirZonaDeAcciones(Ticket ticket) {
    final esTecnico = widget.perfil.rol == Roles.tecnico;
    if (!esTecnico) return [];

    final puedeTomarla =
        ticket.estado == EstadosTicket.pendiente && ticket.asignadoA == null;

    final esElTecnicoResponsable = ticket.asignadoA == widget.perfil.id;
    final estadoSiguiente = TextosTicket.estadoSiguiente(ticket.estado);
    final puedeAvanzar = esElTecnicoResponsable && estadoSiguiente != null;

    if (!puedeTomarla && !puedeAvanzar) return [];

    final colorDelError = Theme.of(context).colorScheme.error;

    return [
      const SizedBox(height: 12),
      EntradaEscalonada(
        posicion: 4,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Atención (solo técnico)',
                  style: TextStyle(fontWeight: FontWeight.w600),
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
                BotonPrincipal(
                  texto: puedeTomarla
                      ? 'Tomar esta solicitud'
                      : TextosTicket.textoDelBotonParaAvanzarA(estadoSiguiente!),
                  estaCargando: _estaActualizando,
                  alPresionar: puedeTomarla
                      ? _tomarSolicitud
                      : () => _avanzarAlSiguienteEstado(estadoSiguiente!),
                ),
              ],
            ),
          ),
        ),
      ),
    ];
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