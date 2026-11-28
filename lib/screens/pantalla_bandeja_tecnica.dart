import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/perfil_usuario.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/screens/pantalla_detalle_ticket.dart';
import 'package:techhelp/services/servicio_tickets.dart';
import 'package:techhelp/utils/navegacion.dart';
import 'package:techhelp/widgets/tarjeta_ticket.dart';

class PantallaBandejaTecnica extends StatefulWidget {
  final PerfilUsuario perfil;

  const PantallaBandejaTecnica({super.key, required this.perfil});

  @override
  State<PantallaBandejaTecnica> createState() => _EstadoPantallaBandejaTecnica();
}

class _EstadoPantallaBandejaTecnica extends State<PantallaBandejaTecnica> {
  late Future<List<Ticket>> _futuroDeLosSinAsignar;
  late Future<List<Ticket>> _futuroDeMisCasos;

  /// Id de la solicitud que se está tomando (evita toques repetidos).
  String? _idDeLaSolicitudQueSeEstaTomando;

  @override
  void initState() {
    super.initState();
    _futuroDeLosSinAsignar = ServicioTickets.listarTicketsSinAsignar();
    _futuroDeMisCasos = ServicioTickets.listarTicketsAsignadosAMi();
  }

  void _recargarListas() {
    setState(() {
      _futuroDeLosSinAsignar = ServicioTickets.listarTicketsSinAsignar();
      _futuroDeMisCasos = ServicioTickets.listarTicketsAsignadosAMi();
    });
  }

  /// Se usa al deslizar hacia abajo: espera a que terminen las cargas.
  Future<void> _actualizarDeslizando() async {
    _recargarListas();
    try {
      await Future.wait([_futuroDeLosSinAsignar, _futuroDeMisCasos]);
    } catch (_) {
      // Los errores se muestran en pantalla; aquí solo se termina el giro.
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
    _recargarListas();
  }

  Future<void> _tomarSolicitudDesdeLaLista(Ticket ticket) async {
    setState(() => _idDeLaSolicitudQueSeEstaTomando = ticket.id);

    String mensajeParaLaPersona;
    try {
      await ServicioTickets.tomarTicket(ticket.id);
      mensajeParaLaPersona = 'Solicitud tomada. Ahora está en "Mis casos".';
    } on ErrorTickets catch (error) {
      mensajeParaLaPersona = error.mensaje;
    }

    if (!mounted) return;

    setState(() => _idDeLaSolicitudQueSeEstaTomando = null);
    _recargarListas();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensajeParaLaPersona)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Bandeja técnica'),
          actions: [
            IconButton(
              tooltip: 'Actualizar',
              icon: const Icon(Icons.refresh),
              onPressed: _recargarListas,
            ),
            IconButton(
              tooltip: 'Cerrar sesión',
              icon: const Icon(Icons.logout),
              onPressed: () => cerrarSesionYVolverAlLogin(context),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Sin asignar'),
              Tab(text: 'Mis casos'),
            ],
          ),
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Text(
                  'Hola, ${widget.perfil.nombreCompleto}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _construirLista(
                      futuro: _futuroDeLosSinAsignar,
                      tituloSiEstaVacia: 'No hay solicitudes sin asignar.',
                      detalleSiEstaVacia:
                          'Cuando alguien cree una solicitud, aparecerá aquí.',
                      conBotonParaTomar: true,
                    ),
                    _construirLista(
                      futuro: _futuroDeMisCasos,
                      tituloSiEstaVacia: 'Aún no tienes casos asignados.',
                      detalleSiEstaVacia:
                          'Toma una solicitud desde la pestaña "Sin asignar".',
                      conBotonParaTomar: false,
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

  Widget _construirLista({
    required Future<List<Ticket>> futuro,
    required String tituloSiEstaVacia,
    required String detalleSiEstaVacia,
    required bool conBotonParaTomar,
  }) {
    return FutureBuilder<List<Ticket>>(
      future: futuro,
      builder: (contexto, instantanea) {
        if (instantanea.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        if (instantanea.hasError) {
          final error = instantanea.error;
          final mensaje = error is ErrorTickets
              ? error.mensaje
              : 'Ocurrió un problema al cargar las solicitudes.';

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    mensaje,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _recargarListas,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(180, 48),
                    ),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          );
        }

        final tickets = instantanea.data ?? [];

        if (tickets.isEmpty) {
          return RefreshIndicator(
            onRefresh: _actualizarDeslizando,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(32),
              children: [
                const SizedBox(height: 60),
                const Icon(Icons.inbox_outlined, size: 56),
                const SizedBox(height: 12),
                Text(
                  tituloSiEstaVacia,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(detalleSiEstaVacia, textAlign: TextAlign.center),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _actualizarDeslizando,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            itemCount: tickets.length,
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (_, posicion) {
              final ticket = tickets[posicion];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TarjetaTicket(
                    ticket: ticket,
                    alTocar: () => _abrirDetalle(ticket),
                  ),
                  if (conBotonParaTomar) ...[
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: _idDeLaSolicitudQueSeEstaTomando == null
                          ? () => _tomarSolicitudDesdeLaLista(ticket)
                          : null,
                      child: _idDeLaSolicitudQueSeEstaTomando == ticket.id
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 3),
                            )
                          : const Text('Tomar solicitud'),
                    ),
                  ],
                ],
              );
            },
          ),
        );
      },
    );
  }
}