import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/perfil_usuario.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/screens/pantalla_detalle_ticket.dart';
import 'package:techhelp/screens/pantalla_nuevo_ticket.dart';
import 'package:techhelp/services/servicio_tickets.dart';
import 'package:techhelp/utils/constantes_app.dart';
import 'package:techhelp/utils/navegacion.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/widgets/boton_principal.dart';
import 'package:techhelp/widgets/boton_tema.dart';
import 'package:techhelp/widgets/controles_seleccion.dart';
import 'package:techhelp/widgets/entrada_escalonada.dart';
import 'package:techhelp/widgets/esqueletos.dart';
import 'package:techhelp/widgets/estados_de_pantalla.dart';
import 'package:techhelp/widgets/tarjeta_ticket.dart';

class PantallaInicioSolicitante extends StatefulWidget {
  final PerfilUsuario perfil;

  const PantallaInicioSolicitante({super.key, required this.perfil});

  @override
  State<PantallaInicioSolicitante> createState() =>
      _EstadoPantallaInicioSolicitante();
}

class _EstadoPantallaInicioSolicitante
    extends State<PantallaInicioSolicitante> {
  static const String _filtroTodas = 'todas';
  static const String _filtroActivas = 'activas';
  static const String _filtroResueltas = 'resueltas';

  static const Map<String, String> _opcionesDeFiltro = {
    _filtroTodas: 'Todas',
    _filtroActivas: 'Activas',
    _filtroResueltas: 'Resueltas',
  };

  late Future<List<Ticket>> _futuroDeLosTickets;
  String _filtroElegido = _filtroTodas;

  @override
  void initState() {
    super.initState();
    _futuroDeLosTickets = ServicioTickets.listarMisTickets();
  }

  void _recargarLaLista() {
    setState(() {
      _futuroDeLosTickets = ServicioTickets.listarMisTickets();
    });
  }

  /// Se usa al deslizar hacia abajo: espera a que termine la carga.
  Future<void> _actualizarDeslizando() async {
    _recargarLaLista();
    try {
      await _futuroDeLosTickets;
    } catch (_) {
      // El error ya se muestra en pantalla; aquí solo se termina el giro.
    }
  }

  List<Ticket> _aplicarFiltro(List<Ticket> todosLosTickets) {
    switch (_filtroElegido) {
      case _filtroActivas:
        return todosLosTickets
            .where(
              (ticket) =>
                  ticket.estado != EstadosTicket.resuelto &&
                  ticket.estado != EstadosTicket.cancelado,
            )
            .toList();
      case _filtroResueltas:
        return todosLosTickets
            .where((ticket) => ticket.estado == EstadosTicket.resuelto)
            .toList();
      default:
        return todosLosTickets;
    }
  }

  Future<void> _abrirDetalle(Ticket ticket) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PantallaDetalleTicket(
          idDelTicket: ticket.id,
          perfil: widget.perfil,
        ),
      ),
    );

    if (!mounted) return;
    _recargarLaLista();
  }

  Future<void> _abrirFormularioDeNuevaSolicitud() async {
    final fotosQueFallaron = await Navigator.of(
      context,
    ).push<int>(MaterialPageRoute(builder: (_) => const PantallaNuevoTicket()));

    // null = la persona canceló y no se creó nada.
    if (fotosQueFallaron == null || !mounted) return;

    _recargarLaLista();

    final mensaje = fotosQueFallaron == 0
        ? 'Solicitud enviada correctamente.'
        : 'Solicitud enviada, pero $fotosQueFallaron foto(s) no se pudieron '
              'subir. Puedes agregarlas desde el detalle.';

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis solicitudes'),
        actions: [
          const BotonTema(),
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _recargarLaLista,
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () => cerrarSesionYVolverAlLogin(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hola, ${widget.perfil.nombreCompleto}',
                    style: TextStyle(
                      fontSize: 15,
                      color: context.coloresTechhelp.textoSecundario,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SelectorSegmentado<String>(
                    opciones: _opcionesDeFiltro,
                    valorElegido: _filtroElegido,
                    alElegir: (valor) => setState(() => _filtroElegido = valor),
                  ),
                ],
              ),
            ),
            Expanded(child: _construirContenidoDeLaLista()),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: BotonPrincipal(
                texto: 'Nueva solicitud',
                icono: Icons.add,
                alPresionar: _abrirFormularioDeNuevaSolicitud,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirContenidoDeLaLista() {
    return FutureBuilder<List<Ticket>>(
      future: _futuroDeLosTickets,
      builder: (contexto, instantanea) {
        if (instantanea.connectionState != ConnectionState.done) {
          return const EsqueletosDeTarjetas();
        }

        if (instantanea.hasError) {
          final error = instantanea.error;
          return EstadoDeError(
            mensaje: error is ErrorTickets
                ? error.mensaje
                : 'Ocurrió un problema al cargar tus solicitudes.',
            alReintentar: _recargarLaLista,
          );
        }

        final todosLosTickets = instantanea.data ?? [];
        final ticketsVisibles = _aplicarFiltro(todosLosTickets);

        if (ticketsVisibles.isEmpty) {
          final noTieneNinguna = todosLosTickets.isEmpty;

          return RefreshIndicator(
            onRefresh: _actualizarDeslizando,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                EstadoVacio(
                  icono: Icons.inbox_outlined,
                  titulo: noTieneNinguna
                      ? 'Aún no tienes solicitudes.'
                      : 'No hay solicitudes en este filtro.',
                  detalle: noTieneNinguna
                      ? 'Toca "Nueva solicitud" para pedir ayuda técnica.'
                      : 'Prueba con otra opción.',
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _actualizarDeslizando,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: ticketsVisibles.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, posicion) => EntradaEscalonada(
              posicion: posicion,
              child: TarjetaTicket(
                ticket: ticketsVisibles[posicion],
                alTocar: () => _abrirDetalle(ticketsVisibles[posicion]),
              ),
            ),
          ),
        );
      },
    );
  }
}
