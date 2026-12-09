import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/perfil_usuario.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/screens/pantalla_categorias.dart';
import 'package:techhelp/screens/pantalla_detalle_ticket.dart';
import 'package:techhelp/screens/pantalla_panel_administrador.dart';
import 'package:techhelp/screens/pantalla_usuarios.dart';
import 'package:techhelp/services/servicio_tickets.dart';
import 'package:techhelp/utils/filtro_solicitudes.dart';
import 'package:techhelp/utils/formato_fechas.dart';
import 'package:techhelp/utils/navegacion.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/textos_ticket.dart';
import 'package:techhelp/widgets/barra_de_filtros.dart';
import 'package:techhelp/widgets/boton_tema.dart';
import 'package:techhelp/widgets/controles_seleccion.dart';
import 'package:techhelp/widgets/etiqueta_eliminada.dart';
import 'package:techhelp/widgets/etiqueta_estado.dart';
import 'package:techhelp/widgets/marco_responsivo.dart';
import 'package:techhelp/widgets/paginador.dart';
import 'package:techhelp/widgets/panel_cristal.dart';
import 'package:techhelp/widgets/tarjeta_conteo.dart';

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
                const SizedBox(height: 8),
                IconButton(
                  tooltip: 'Cerrar sesión',
                  icon: Icon(
                    Icons.logout,
                    color: Theme.of(context).colorScheme.error,
                  ),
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
  bool _verEliminadas = false;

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
    final colores = context.coloresTechhelp;
    final vigentes = todos.where((t) => !t.estaEliminado).toList();
    final eliminadas = todos.where((t) => t.estaEliminado).toList();
    final base = _verEliminadas ? eliminadas : vigentes;

    int contar(String estado) =>
        vigentes.where((t) => t.estado == estado).length;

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
            Row(
              children: [
                Expanded(
                  child: TarjetaConteo(
                    titulo: 'Total',
                    cantidad: vigentes.length,
                    colorDelNumero: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TarjetaConteo(
                    titulo: 'Pendientes',
                    cantidad: contar('pendiente'),
                    colorDelNumero: colores.pendiente.texto,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TarjetaConteo(
                    titulo: 'Asignados',
                    cantidad: contar('asignado'),
                    colorDelNumero: colores.asignado.texto,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TarjetaConteo(
                    titulo: 'En proceso',
                    cantidad: contar('en_proceso'),
                    colorDelNumero: colores.enProceso.texto,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TarjetaConteo(
                    titulo: 'Resueltos',
                    cantidad: contar('resuelto'),
                    colorDelNumero: colores.resuelto.texto,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            PanelCristal(
              conDesenfoque: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: SelectorSegmentado<bool>(
                        opciones: {
                          false: 'Vigentes (${vigentes.length})',
                          true: 'Eliminadas (${eliminadas.length})',
                        },
                        valorElegido: _verEliminadas,
                        alElegir: (valor) {
                          setState(() => _verEliminadas = valor);
                          _controladorDeLista.cambiarFiltro(
                            _controladorDeLista.filtro,
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  BarraDeFiltros(
                    filtro: _controladorDeLista.filtro,
                    alCambiar: _controladorDeLista.cambiarFiltro,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (base.isEmpty)
              PanelCristal(
                conDesenfoque: false,
                child: Text(
                  _verEliminadas
                      ? 'No hay solicitudes eliminadas.'
                      : 'Aún no hay solicitudes en el sistema.',
                ),
              )
            else if (filtrados.isEmpty)
              const PanelCristal(
                conDesenfoque: false,
                child: Text('Ninguna solicitud coincide con los filtros.'),
              )
            else
              PanelCristal(
                conDesenfoque: false,
                padding: EdgeInsets.zero,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: LayoutBuilder(
                    builder: (contexto, restricciones) => SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: restricciones.maxWidth,
                        ),
                        child: DataTable(
                          showCheckboxColumn: false,
                          columnSpacing: 28,
                          columns: const [
                            DataColumn(label: Text('TÍTULO')),
                            DataColumn(label: Text('CATEGORÍA')),
                            DataColumn(label: Text('PRIORIDAD')),
                            DataColumn(label: Text('UBICACIÓN')),
                            DataColumn(label: Text('ESTADO')),
                            DataColumn(label: Text('CREADA')),
                          ],
                          rows: [
                            for (final ticket in visibles)
                              DataRow(
                                onSelectChanged: (_) => _abrirDetalle(ticket),
                                cells: [
                                  DataCell(
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 360,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              ticket.titulo,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (ticket.estaEliminado) ...[
                                            const SizedBox(width: 8),
                                            const EtiquetaEliminada(),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      TextosTicket.categoria(ticket.categoria),
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      TextosTicket.prioridad(ticket.prioridad),
                                    ),
                                  ),
                                  DataCell(Text(ticket.ubicacion)),
                                  DataCell(EtiquetaEstado(estado: ticket.estado)),
                                  DataCell(
                                    Text(
                                      FormatoFechas.fechaYHora(ticket.creadoEn),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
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