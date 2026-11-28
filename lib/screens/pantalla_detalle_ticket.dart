import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/perfil_usuario.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/services/servicio_perfiles.dart';
import 'package:techhelp/services/servicio_tickets.dart';
import 'package:techhelp/utils/constantes_app.dart';
import 'package:techhelp/utils/formato_fechas.dart';
import 'package:techhelp/utils/textos_ticket.dart';
import 'package:techhelp/widgets/etiqueta_estado.dart';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de la solicitud'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: (_estaCargando || _estaActualizando)
                ? null
                : _cargarDatos,
          ),
        ],
      ),
      body: SafeArea(child: _construirCuerpo()),
    );
  }

  Widget _construirCuerpo() {
    if (_estaCargando) {
      return const Center(child: CircularProgressIndicator());
    }

    final ticket = _ticket;

    if (_mensajeDeErrorDeCarga != null || ticket == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _mensajeDeErrorDeCarga ??
                    'No se pudo cargar la solicitud. Inténtalo de nuevo.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _cargarDatos,
                style: FilledButton.styleFrom(minimumSize: const Size(180, 48)),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          ticket.titulo,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: EtiquetaEstado(estado: ticket.estado),
        ),
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: _FilaDeDato(
              etiqueta: 'Descripción',
              valor: ticket.descripcion,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FilaDeDato(
                  etiqueta: 'Categoría',
                  valor: TextosTicket.categoria(ticket.categoria),
                ),
                _FilaDeDato(
                  etiqueta: 'Prioridad',
                  valor: TextosTicket.prioridad(ticket.prioridad),
                ),
                _FilaDeDato(etiqueta: 'Ubicación', valor: ticket.ubicacion),
                _FilaDeDato(
                  etiqueta: 'Solicitante',
                  valor: _nombreDelSolicitante ?? 'Sin información',
                ),
                _FilaDeDato(
                  etiqueta: 'Técnico asignado',
                  valor: ticket.asignadoA == null
                      ? 'Aún no asignado'
                      : (_nombreDelTecnico ?? 'Sin información'),
                ),
                _FilaDeDato(
                  etiqueta: 'Creada',
                  valor: FormatoFechas.fechaYHora(ticket.creadoEn),
                ),
                _FilaDeDato(
                  etiqueta: 'Última actualización',
                  valor: FormatoFechas.fechaYHora(ticket.actualizadoEn),
                ),
              ],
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
      Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Atención (solo técnico)',
                style: TextStyle(fontWeight: FontWeight.w700),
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
              FilledButton(
                onPressed: _estaActualizando
                    ? null
                    : (puedeTomarla
                        ? _tomarSolicitud
                        : () => _avanzarAlSiguienteEstado(estadoSiguiente!)),
                child: _estaActualizando
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      )
                    : Text(
                        puedeTomarla
                            ? 'Tomar esta solicitud'
                            : TextosTicket.textoDelBotonParaAvanzarA(
                                estadoSiguiente!,
                              ),
                      ),
              ),
            ],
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

  const _FilaDeDato({required this.etiqueta, required this.valor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            etiqueta,
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(valor, style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }
}