import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/perfil_usuario.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/screens/pantalla_categorias.dart';
import 'package:techhelp/screens/pantalla_detalle_ticket.dart';
import 'package:techhelp/screens/pantalla_usuarios.dart';
import 'package:techhelp/services/servicio_tickets.dart';
import 'package:techhelp/utils/constantes_app.dart';
import 'package:techhelp/utils/filtro_solicitudes.dart';
import 'package:techhelp/utils/navegacion.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/textos_ticket.dart';
import 'package:techhelp/widgets/barra_distribucion.dart';
import 'package:techhelp/widgets/boton_tema.dart';
import 'package:techhelp/widgets/entrada_escalonada.dart';
import 'package:techhelp/widgets/esqueletos.dart';
import 'package:techhelp/widgets/estados_de_pantalla.dart';
import 'package:techhelp/widgets/lista_paginada_de_solicitudes.dart';
import 'package:techhelp/widgets/tarjeta_conteo.dart';
import 'package:techhelp/widgets/tarjeta_ticket.dart';

class PantallaPanelAdministrador extends StatefulWidget {
  final PerfilUsuario perfil;

  const PantallaPanelAdministrador({super.key, required this.perfil});

  @override
  State<PantallaPanelAdministrador> createState() =>
      _EstadoPantallaPanelAdministrador();
}

class _EstadoPantallaPanelAdministrador
    extends State<PantallaPanelAdministrador> {
  late Future<List<Ticket>> _futuroDeLosTickets;
  final ControladorDeLista _controladorDeLista = ControladorDeLista();

  bool _mostrarEliminadas = false;

  @override
  void initState() {
    super.initState();
    _futuroDeLosTickets = ServicioTickets.listarTodosLosTickets();
  }

  @override
  void dispose() {
    _controladorDeLista.dispose();
    super.dispose();
  }

  void _recargarLaLista() {
    setState(() {
      _futuroDeLosTickets = ServicioTickets.listarTodosLosTickets();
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

  Future<void> _abrirPantalla(Widget pantalla) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => pantalla),
    );

    if (!mounted) return;
    _recargarLaLista();
  }

  Future<void> _abrirDetalle(Ticket ticket) {
    return _abrirPantalla(
      PantallaDetalleTicket(idDelTicket: ticket.id, perfil: widget.perfil),
    );
  }

  /// Cuenta cuántos tickets hay en cada estado.
  Map<String, int> _contarPorEstado(List<Ticket> tickets) {
    final conteoPorEstado = <String, int>{
      for (final estado in TextosTicket.estadosVisibles.keys) estado: 0,
    };

    for (final ticket in tickets) {
      conteoPorEstado[ticket.estado] =
          (conteoPorEstado[ticket.estado] ?? 0) + 1;
    }

    return conteoPorEstado;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel'),
        actions: [
          const BotonTema(),
          IconButton(
            tooltip: 'Usuarios',
            icon: const Icon(Icons.group_outlined),
            onPressed: () => _abrirPantalla(
              PantallaUsuarios(perfilDelAdministrador: widget.perfil),
            ),
          ),
          IconButton(
            tooltip: 'Categorías',
            icon: const Icon(Icons.category_outlined),
            onPressed: () => _abrirPantalla(const PantallaCategorias()),
          ),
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
        child: FutureBuilder<List<Ticket>>(
          future: _futuroDeLosTickets,
          builder: (contexto, instantanea) {
            if (instantanea.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.only(top: 8),
                child: EsqueletosDeTarjetas(cantidad: 4),
              );
            }

            if (instantanea.hasError) {
              final error = instantanea.error;
              return EstadoDeError(
                mensaje: error is ErrorTickets
                    ? error.mensaje
                    : 'Ocurrió un problema al cargar las solicitudes.',
                alReintentar: _recargarLaLista,
              );
            }

            return _construirPanel(instantanea.data ?? []);
          },
        ),
      ),
    );
  }

  Widget _construirPanel(List<Ticket> todosLosTickets) {
    final colores = context.coloresTechhelp;

    // Los conteos solo consideran solicitudes que no están eliminadas.
    final ticketsVigentes =
        todosLosTickets.where((ticket) => !ticket.estaEliminado).toList();
    final cantidadDeEliminadas = todosLosTickets.length - ticketsVigentes.length;

    final conteoPorEstado = _contarPorEstado(ticketsVigentes);
    final pendientes = conteoPorEstado[EstadosTicket.pendiente] ?? 0;
    final asignados = conteoPorEstado[EstadosTicket.asignado] ?? 0;
    final enProceso = conteoPorEstado[EstadosTicket.enProceso] ?? 0;
    final resueltos = conteoPorEstado[EstadosTicket.resuelto] ?? 0;
    final canceladas = conteoPorEstado[EstadosTicket.cancelado] ?? 0;

    final ticketsParaLaLista =
        _mostrarEliminadas ? todosLosTickets : ticketsVigentes;

    final encabezado = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hola, ${widget.perfil.nombreCompleto}',
          style: TextStyle(fontSize: 15, color: colores.textoSecundario),
        ),
        const SizedBox(height: 16),
        EntradaEscalonada(
          posicion: 0,
          child: TarjetaConteo(
            titulo: 'Total de solicitudes',
            cantidad: ticketsVigentes.length,
            colorDelNumero: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: 12),
        EntradaEscalonada(
          posicion: 1,
          child: Row(
            children: [
              Expanded(
                child: TarjetaConteo(
                  titulo: 'Pendientes',
                  cantidad: pendientes,
                  colorDelNumero: colores.pendiente.texto,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TarjetaConteo(
                  titulo: 'Asignados',
                  cantidad: asignados,
                  colorDelNumero: colores.asignado.texto,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        EntradaEscalonada(
          posicion: 2,
          child: Row(
            children: [
              Expanded(
                child: TarjetaConteo(
                  titulo: 'En proceso',
                  cantidad: enProceso,
                  colorDelNumero: colores.enProceso.texto,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TarjetaConteo(
                  titulo: 'Resueltos',
                  cantidad: resueltos,
                  colorDelNumero: colores.resuelto.texto,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        EntradaEscalonada(
          posicion: 3,
          child: BarraDistribucion(
            segmentos: [
              SegmentoDeBarra(
                cantidad: pendientes,
                color: colores.pendiente.texto,
              ),
              SegmentoDeBarra(
                cantidad: asignados,
                color: colores.asignado.texto,
              ),
              SegmentoDeBarra(
                cantidad: enProceso,
                color: colores.enProceso.texto,
              ),
              SegmentoDeBarra(
                cantidad: resueltos,
                color: colores.resuelto.texto,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Canceladas: $canceladas · Eliminadas: $cantidadDeEliminadas',
          style: TextStyle(fontSize: 13, color: colores.textoSecundario),
        ),
        const SizedBox(height: 24),
        const Text(
          'Todas las solicitudes',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Mostrar eliminadas'),
          value: _mostrarEliminadas,
          onChanged: (valor) => setState(() => _mostrarEliminadas = valor),
        ),
      ],
    );

    return ListaPaginadaDeSolicitudes(
      controlador: _controladorDeLista,
      tickets: ticketsParaLaLista,
      alActualizar: _actualizarDeslizando,
      tituloSiNoHay: 'Aún no hay solicitudes en el sistema.',
      encabezado: encabezado,
      constructorDeTarjeta: _construirTarjeta,
    );
  }

  Widget _construirTarjeta(Ticket ticket) {
    final tarjeta = TarjetaTicket(
      ticket: ticket,
      alTocar: () => _abrirDetalle(ticket),
    );

    if (!ticket.estaEliminado) return tarjeta;

    // Las eliminadas se ven atenuadas y con una nota.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 4),
          child: Text(
            'Eliminada',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.coloresTechhelp.textoSecundario,
            ),
          ),
        ),
        Opacity(opacity: 0.55, child: tarjeta),
      ],
    );
  }
}