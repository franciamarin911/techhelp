import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/perfil_usuario.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/screens/pantalla_categorias.dart';
import 'package:techhelp/screens/pantalla_detalle_ticket.dart';
import 'package:techhelp/screens/pantalla_panel_administrador.dart';
import 'package:techhelp/screens/pantalla_usuarios.dart';
import 'package:techhelp/services/servicio_tickets.dart';
import 'package:techhelp/utils/formato_fechas.dart';
import 'package:techhelp/utils/navegacion.dart';
import 'package:techhelp/utils/textos_ticket.dart';
import 'package:techhelp/widgets/boton_tema.dart';
import 'package:techhelp/widgets/etiqueta_estado.dart';
import 'package:techhelp/widgets/marco_responsivo.dart';
import 'package:techhelp/utils/filtro_solicitudes.dart';
import 'package:techhelp/widgets/barra_de_filtros.dart';
import 'package:techhelp/widgets/paginador.dart';

class PantallaAdministradorAdaptable extends StatefulWidget {
  final PerfilUsuario perfil;

  const PantallaAdministradorAdaptable({super.key, required this.perfil});

  @override
  State<PantallaAdministradorAdaptable> createState() =>
      _EstadoPantallaAdministradorAdaptable();
}

class _EstadoPantallaAdministradorAdaptable
    extends State<PantallaAdministradorAdaptable> {
  static const double _anchoMinimoDeEscritorio = 900;

  int _seccion = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final esAncha =
        MediaQuery.sizeOf(context).width >= _anchoMinimoDeEscritorio;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) usarAnchoCompleto.value = esAncha;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      usarAnchoCompleto.value = false;
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width < _anchoMinimoDeEscritorio) {
      return PantallaPanelAdministrador(perfil: widget.perfil);
    }

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _seccion,
            labelType: NavigationRailLabelType.all,
            onDestinationSelected: (posicion) =>
                setState(() => _seccion = posicion),
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.dashboard_outlined),
                label: Text('Solicitudes'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.group_outlined),
                label: Text('Usuarios'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.category_outlined),
                label: Text('Categorías'),
              ),
            ],
            trailing: Column(
              children: [
                const SizedBox(height: 16),
                const BotonTema(),
                IconButton(
                  tooltip: 'Cerrar sesión',
                  icon: const Icon(Icons.logout),
                  onPressed: () => cerrarSesionYVolverAlLogin(context),
                ),
              ],
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: _construirSeccion()),
        ],
      ),
    );
  }

  Widget _construirSeccion() {
    switch (_seccion) {
      case 1:
        return PantallaUsuarios(perfilDelAdministrador: widget.perfil);
      case 2:
        return const PantallaCategorias();
      default:
        return _TablaDeSolicitudes(perfil: widget.perfil);
    }
  }
}

class _TablaDeSolicitudes extends StatefulWidget {
  final PerfilUsuario perfil;

  const _TablaDeSolicitudes({required this.perfil});

  @override
  State<_TablaDeSolicitudes> createState() => _EstadoTablaDeSolicitudes();
}

class _EstadoTablaDeSolicitudes extends State<_TablaDeSolicitudes> {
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

  void _recargar() {
    setState(() {
      _futuroDeLosTickets = ServicioTickets.listarTodosLosTickets();
    });
  }

  Future<void> _abrirDetalle(Ticket ticket) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PantallaCentrada(
          child: PantallaDetalleTicket(
            idDelTicket: ticket.id,
            perfil: widget.perfil,
          ),
        ),
      ),
    );
    if (mounted) _recargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Hola, ${widget.perfil.nombreCompleto}'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _recargar,
          ),
        ],
      ),
      body: FutureBuilder<List<Ticket>>(
        future: _futuroDeLosTickets,
        builder: (contexto, instantanea) {
          if (instantanea.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (instantanea.hasError) {
            final error = instantanea.error;
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    error is ErrorTickets
                        ? error.mensaje
                        : 'No se pudieron cargar las solicitudes.',
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _recargar,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }
          return _construirContenido(instantanea.data ?? []);
        },
      ),
    );
  }

  Widget _construirContenido(List<Ticket> todos) {
    final vigentes = todos.where((t) => !t.estaEliminado).toList();
    final base = _mostrarEliminadas ? todos : vigentes;

    return ListenableBuilder(
      listenable: _controladorDeLista,
      builder: (contexto, _) {
        const tamano = FiltroSolicitudes.tamanoDePagina;
        final filtrados = _controladorDeLista.filtro.aplicar(base);
        final totalDePaginas =
            filtrados.isEmpty ? 1 : (filtrados.length + tamano - 1) ~/ tamano;
        final pagina = _controladorDeLista.pagina >= totalDePaginas
            ? totalDePaginas - 1
            : _controladorDeLista.pagina;
        final inicio = pagina * tamano;
        final fin = inicio + tamano > filtrados.length
            ? filtrados.length
            : inicio + tamano;
        final visibles = filtrados.sublist(inicio, fin);

        return ListView(
          key: ValueKey('pagina-${_controladorDeLista.saltos}'),
          padding: const EdgeInsets.all(24),
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                Chip(label: Text('Total: ${vigentes.length}')),
                for (final estado in TextosTicket.estadosVisibles.entries)
                  Chip(
                    label: Text(
                      '${estado.value}: '
                      '${vigentes.where((t) => t.estado == estado.key).length}',
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: BarraDeFiltros(
                  filtro: _controladorDeLista.filtro,
                  alCambiar: _controladorDeLista.cambiarFiltro,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('Mostrar eliminadas'),
                selected: _mostrarEliminadas,
                onSelected: (valor) =>
                    setState(() => _mostrarEliminadas = valor),
              ),
            ),
            const SizedBox(height: 16),
            if (base.isEmpty)
              const Text('Aún no hay solicitudes en el sistema.')
            else if (filtrados.isEmpty)
              const Text('Ninguna solicitud coincide con los filtros.')
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  showCheckboxColumn: false,
                  columns: const [
                    DataColumn(label: Text('Título')),
                    DataColumn(label: Text('Categoría')),
                    DataColumn(label: Text('Prioridad')),
                    DataColumn(label: Text('Ubicación')),
                    DataColumn(label: Text('Estado')),
                    DataColumn(label: Text('Creada')),
                  ],
                  rows: [
                    for (final ticket in visibles)
                      DataRow(
                        onSelectChanged: (_) => _abrirDetalle(ticket),
                        cells: [
                          DataCell(
                            Text(
                              ticket.estaEliminado
                                  ? '${ticket.titulo} (eliminada)'
                                  : ticket.titulo,
                            ),
                          ),
                          DataCell(
                            Text(TextosTicket.categoria(ticket.categoria)),
                          ),
                          DataCell(
                            Text(TextosTicket.prioridad(ticket.prioridad)),
                          ),
                          DataCell(Text(ticket.ubicacion)),
                          DataCell(EtiquetaEstado(estado: ticket.estado)),
                          DataCell(
                            Text(FormatoFechas.fechaYHora(ticket.creadoEn)),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Paginador(
              paginaActual: pagina,
              totalDeElementos: filtrados.length,
              tamanoDePagina: tamano,
              alCambiarPagina: _controladorDeLista.irAPagina,
            ),
          ],
        );
      },
    );
  }
}