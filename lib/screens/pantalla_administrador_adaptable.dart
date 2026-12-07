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
  String _busqueda = '';
  String _estado = 'todos';
  bool _mostrarEliminadas = false;

  @override
  void initState() {
    super.initState();
    _futuroDeLosTickets = ServicioTickets.listarTodosLosTickets();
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
    final visibles = (_mostrarEliminadas ? todos : vigentes).where((t) {
      final coincideElEstado = _estado == 'todos' || t.estado == _estado;
      final coincideElTitulo =
          t.titulo.toLowerCase().contains(_busqueda.toLowerCase());
      return coincideElEstado && coincideElTitulo;
    }).toList();

    return ListView(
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
        Wrap(
          spacing: 16,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 280,
              child: TextFormField(
                initialValue: _busqueda,
                decoration: const InputDecoration(
                  labelText: 'Buscar por título',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (valor) => setState(() => _busqueda = valor),
              ),
            ),
            SizedBox(
              width: 200,
              child: DropdownButtonFormField<String>(
                initialValue: _estado,
                decoration: const InputDecoration(labelText: 'Estado'),
                items: [
                  const DropdownMenuItem(value: 'todos', child: Text('Todos')),
                  for (final estado in TextosTicket.estadosVisibles.entries)
                    DropdownMenuItem(
                      value: estado.key,
                      child: Text(estado.value),
                    ),
                ],
                onChanged: (valor) =>
                    setState(() => _estado = valor ?? 'todos'),
              ),
            ),
            FilterChip(
              label: const Text('Mostrar eliminadas'),
              selected: _mostrarEliminadas,
              onSelected: (valor) =>
                  setState(() => _mostrarEliminadas = valor),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (visibles.isEmpty)
          const Text('No hay solicitudes para mostrar.')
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
      ],
    );
  }
}