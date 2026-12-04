import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/perfil_usuario.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/screens/pantalla_detalle_ticket.dart';
import 'package:techhelp/screens/pantalla_usuarios.dart';
import 'package:techhelp/services/servicio_tickets.dart';
import 'package:techhelp/utils/constantes_app.dart';
import 'package:techhelp/utils/navegacion.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/textos_ticket.dart';
import 'package:techhelp/widgets/barra_distribucion.dart';
import 'package:techhelp/widgets/boton_tema.dart';
import 'package:techhelp/widgets/entrada_escalonada.dart';
import 'package:techhelp/widgets/esqueletos.dart';
import 'package:techhelp/widgets/estados_de_pantalla.dart';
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
  /// Valor especial de los filtros que significa "no filtrar".
  static const String _valorTodos = 'todos';

  late Future<List<Ticket>> _futuroDeLosTickets;

  String _estadoFiltrado = _valorTodos;
  String _categoriaFiltrada = _valorTodos;

  @override
  void initState() {
    super.initState();
    _futuroDeLosTickets = ServicioTickets.listarTodosLosTickets();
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

  void _quitarFiltros() {
    setState(() {
      _estadoFiltrado = _valorTodos;
      _categoriaFiltrada = _valorTodos;
    });
  }

  bool get _hayFiltrosActivos =>
      _estadoFiltrado != _valorTodos || _categoriaFiltrada != _valorTodos;

  /// Aplica los filtros elegidos sobre la lista completa.
  List<Ticket> _aplicarFiltros(List<Ticket> todosLosTickets) {
    return todosLosTickets.where((ticket) {
      final coincideElEstado =
          _estadoFiltrado == _valorTodos || ticket.estado == _estadoFiltrado;
      final coincideLaCategoria =
          _categoriaFiltrada == _valorTodos ||
          ticket.categoria == _categoriaFiltrada;
      return coincideElEstado && coincideLaCategoria;
    }).toList();
  }

  /// Cuenta cuántos tickets hay en cada estado.
  Map<String, int> _contarPorEstado(List<Ticket> todosLosTickets) {
    final conteoPorEstado = <String, int>{
      for (final estado in TextosTicket.estadosVisibles.keys) estado: 0,
    };

    for (final ticket in todosLosTickets) {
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
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    PantallaUsuarios(perfilDelAdministrador: widget.perfil),
              ),
            ),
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
    final conteoPorEstado = _contarPorEstado(todosLosTickets);
    final ticketsFiltrados = _aplicarFiltros(todosLosTickets);

    final pendientes = conteoPorEstado[EstadosTicket.pendiente] ?? 0;
    final asignados = conteoPorEstado[EstadosTicket.asignado] ?? 0;
    final enProceso = conteoPorEstado[EstadosTicket.enProceso] ?? 0;
    final resueltos = conteoPorEstado[EstadosTicket.resuelto] ?? 0;

    return RefreshIndicator(
      onRefresh: _actualizarDeslizando,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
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
              cantidad: todosLosTickets.length,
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
          const SizedBox(height: 28),
          const Text(
            'Todas las solicitudes',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _construirFiltro(
                  etiqueta: 'Estado',
                  valorElegido: _estadoFiltrado,
                  opciones: TextosTicket.estadosVisibles,
                  alElegir: (valor) => setState(() => _estadoFiltrado = valor),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _construirFiltro(
                  etiqueta: 'Categoría',
                  valorElegido: _categoriaFiltrada,
                  opciones: CategoriasTicket.nombresVisibles,
                  alElegir: (valor) =>
                      setState(() => _categoriaFiltrada = valor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Mostrando ${ticketsFiltrados.length} de ${todosLosTickets.length}',
            style: TextStyle(fontSize: 13, color: colores.textoSecundario),
          ),
          const SizedBox(height: 12),
          ..._construirLista(todosLosTickets, ticketsFiltrados),
        ],
      ),
    );
  }

  /// Menú desplegable de filtro. La opción "Todos" quita el filtro.
  Widget _construirFiltro({
    required String etiqueta,
    required String valorElegido,
    required Map<String, String> opciones,
    required ValueChanged<String> alElegir,
  }) {
    return DropdownButtonFormField<String>(
      // La llave fuerza a reconstruir el menú cuando se quitan los filtros.
      key: ValueKey('$etiqueta-$valorElegido'),
      initialValue: valorElegido,
      isExpanded: true,
      decoration: InputDecoration(labelText: etiqueta),
      items: [
        const DropdownMenuItem<String>(
          value: _valorTodos,
          child: Text('Todos'),
        ),
        ...opciones.entries.map(
          (opcion) => DropdownMenuItem<String>(
            value: opcion.key,
            child: Text(opcion.value, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
      onChanged: (valor) {
        if (valor == null) return;
        alElegir(valor);
      },
    );
  }

  List<Widget> _construirLista(
    List<Ticket> todosLosTickets,
    List<Ticket> ticketsFiltrados,
  ) {
    // No hay ninguna solicitud en todo el sistema.
    if (todosLosTickets.isEmpty) {
      return const [
        EstadoVacio(
          icono: Icons.inbox_outlined,
          titulo: 'Aún no hay solicitudes en el sistema.',
        ),
      ];
    }

    // Hay solicitudes, pero ninguna cumple los filtros elegidos.
    if (ticketsFiltrados.isEmpty) {
      return [
        const EstadoVacio(
          icono: Icons.filter_alt_off_outlined,
          titulo: 'Ninguna solicitud coincide con los filtros.',
        ),
        if (_hayFiltrosActivos)
          OutlinedButton(
            onPressed: _quitarFiltros,
            child: const Text('Quitar filtros'),
          ),
      ];
    }

    return [
      for (
        var posicion = 0;
        posicion < ticketsFiltrados.length;
        posicion++
      ) ...[
        EntradaEscalonada(
          posicion: posicion,
          child: TarjetaTicket(
            ticket: ticketsFiltrados[posicion],
            alTocar: () => _abrirDetalle(ticketsFiltrados[posicion]),
          ),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }
}
