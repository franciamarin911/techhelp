import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/perfil_usuario.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/screens/pantalla_detalle_ticket.dart';
import 'package:techhelp/services/servicio_tickets.dart';
import 'package:techhelp/utils/constantes_app.dart';
import 'package:techhelp/utils/navegacion.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/textos_ticket.dart';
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
      final coincideLaCategoria = _categoriaFiltrada == _valorTodos ||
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
      conteoPorEstado[ticket.estado] = (conteoPorEstado[ticket.estado] ?? 0) + 1;
    }

    return conteoPorEstado;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel administrador'),
        actions: [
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
              return const Center(child: CircularProgressIndicator());
            }

            if (instantanea.hasError) {
              return _construirError(instantanea.error);
            }

            return _construirPanel(instantanea.data ?? []);
          },
        ),
      ),
    );
  }

  Widget _construirError(Object? error) {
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
              onPressed: _recargarLaLista,
              style: FilledButton.styleFrom(minimumSize: const Size(180, 48)),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirPanel(List<Ticket> todosLosTickets) {
    final conteoPorEstado = _contarPorEstado(todosLosTickets);
    final ticketsFiltrados = _aplicarFiltros(todosLosTickets);

    return RefreshIndicator(
      onRefresh: _actualizarDeslizando,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Hola, ${widget.perfil.nombreCompleto}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          TarjetaConteo(
            titulo: 'Total de solicitudes',
            cantidad: todosLosTickets.length,
            colorDelNumero: TemaApp.colorPrimario,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TarjetaConteo(
                  titulo: 'Pendientes',
                  cantidad: conteoPorEstado[EstadosTicket.pendiente] ?? 0,
                  colorDelNumero: const Color(0xFF92400E),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TarjetaConteo(
                  titulo: 'Asignados',
                  cantidad: conteoPorEstado[EstadosTicket.asignado] ?? 0,
                  colorDelNumero: const Color(0xFF1E40AF),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TarjetaConteo(
                  titulo: 'En proceso',
                  cantidad: conteoPorEstado[EstadosTicket.enProceso] ?? 0,
                  colorDelNumero: const Color(0xFF5B21B6),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TarjetaConteo(
                  titulo: 'Resueltos',
                  cantidad: conteoPorEstado[EstadosTicket.resuelto] ?? 0,
                  colorDelNumero: const Color(0xFF065F46),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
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
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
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
        SizedBox(height: 24),
        Icon(Icons.inbox_outlined, size: 56),
        SizedBox(height: 12),
        Text(
          'Aún no hay solicitudes en el sistema.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ];
    }

    // Hay solicitudes, pero ninguna cumple los filtros elegidos.
    if (ticketsFiltrados.isEmpty) {
      return [
        const SizedBox(height: 24),
        const Icon(Icons.filter_alt_off_outlined, size: 56),
        const SizedBox(height: 12),
        const Text(
          'Ninguna solicitud coincide con los filtros.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        if (_hayFiltrosActivos)
          OutlinedButton(
            onPressed: _quitarFiltros,
            child: const Text('Quitar filtros'),
          ),
      ];
    }

    return [
      for (final ticket in ticketsFiltrados) ...[
        TarjetaTicket(ticket: ticket, alTocar: () => _abrirDetalle(ticket)),
        const SizedBox(height: 12),
      ],
    ];
  }
}