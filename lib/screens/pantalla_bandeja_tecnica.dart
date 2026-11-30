import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/perfil_usuario.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/screens/pantalla_detalle_ticket.dart';
import 'package:techhelp/services/servicio_tickets.dart';
import 'package:techhelp/utils/navegacion.dart';
import 'package:techhelp/widgets/boton_principal.dart';
import 'package:techhelp/widgets/boton_tema.dart';
import 'package:techhelp/widgets/entrada_escalonada.dart';
import 'package:techhelp/widgets/esqueletos.dart';
import 'package:techhelp/widgets/estados_de_pantalla.dart';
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
      HapticFeedback.mediumImpact();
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
            const BotonTema(),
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
          return const Padding(
            padding: EdgeInsets.only(top: 16),
            child: EsqueletosDeTarjetas(),
          );
        }

        if (instantanea.hasError) {
          final error = instantanea.error;
          return EstadoDeError(
            mensaje: error is ErrorTickets
                ? error.mensaje
                : 'Ocurrió un problema al cargar las solicitudes.',
            alReintentar: _recargarListas,
          );
        }

        final tickets = instantanea.data ?? [];

        if (tickets.isEmpty) {
          return RefreshIndicator(
            onRefresh: _actualizarDeslizando,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                EstadoVacio(
                  icono: Icons.inbox_outlined,
                  titulo: tituloSiEstaVacia,
                  detalle: detalleSiEstaVacia,
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _actualizarDeslizando,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            itemCount: tickets.length,
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (_, posicion) {
              final ticket = tickets[posicion];

              return EntradaEscalonada(
                posicion: posicion,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TarjetaTicket(
                      ticket: ticket,
                      alTocar: () => _abrirDetalle(ticket),
                    ),
                    if (conBotonParaTomar) ...[
                      const SizedBox(height: 8),
                      BotonPrincipal(
                        texto: 'Tomar solicitud',
                        estaCargando:
                            _idDeLaSolicitudQueSeEstaTomando == ticket.id,
                        alPresionar: _idDeLaSolicitudQueSeEstaTomando == null
                            ? () => _tomarSolicitudDesdeLaLista(ticket)
                            : null,
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}