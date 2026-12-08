import 'package:material_ui/material_ui.dart';
import 'package:techhelp/services/catalogo_categorias.dart';
import 'package:techhelp/utils/filtro_solicitudes.dart';
import 'package:techhelp/utils/textos_ticket.dart';

/// Buscador, filtros y orden de una lista de solicitudes.
class BarraDeFiltros extends StatefulWidget {
  final FiltroSolicitudes filtro;
  final ValueChanged<FiltroSolicitudes> alCambiar;
  final bool mostrarEstado;

  const BarraDeFiltros({
    super.key,
    required this.filtro,
    required this.alCambiar,
    this.mostrarEstado = true,
  });

  @override
  State<BarraDeFiltros> createState() => _EstadoBarraDeFiltros();
}

class _EstadoBarraDeFiltros extends State<BarraDeFiltros> {
  late final TextEditingController _controladorDeBusqueda;

  @override
  void initState() {
    super.initState();
    _controladorDeBusqueda = TextEditingController(text: widget.filtro.busqueda);
  }

  @override
  void didUpdateWidget(BarraDeFiltros anterior) {
    super.didUpdateWidget(anterior);
    if (widget.filtro.busqueda != _controladorDeBusqueda.text) {
      _controladorDeBusqueda.text = widget.filtro.busqueda;
    }
  }

  @override
  void dispose() {
    _controladorDeBusqueda.dispose();
    super.dispose();
  }

  Widget _menu<T>({
    required String etiqueta,
    required T valor,
    required Map<T, String> opciones,
    required ValueChanged<T> alElegir,
    required double ancho,
  }) {
    // Si la opción elegida ya no existe (por ejemplo una categoría borrada),
    // se muestra la primera.
    final valorSeguro = opciones.containsKey(valor) ? valor : opciones.keys.first;

    return SizedBox(
      width: ancho,
      child: DropdownButtonFormField<T>(
        key: ValueKey('$etiqueta-$valorSeguro'),
        initialValue: valorSeguro,
        isExpanded: true,
        decoration: InputDecoration(labelText: etiqueta),
        items: [
          for (final opcion in opciones.entries)
            DropdownMenuItem<T>(
              value: opcion.key,
              child: Text(opcion.value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (nuevo) {
          if (nuevo != null) alElegir(nuevo);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtro = widget.filtro;

    return LayoutBuilder(
      builder: (contexto, restricciones) {
        final esAncho = restricciones.maxWidth >= 640;
        final anchoDeMenu = esAncho ? 200.0 : (restricciones.maxWidth - 12) / 2;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controladorDeBusqueda,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Buscar por título, descripción o ubicación',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: filtro.busqueda.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Borrar búsqueda',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _controladorDeBusqueda.clear();
                          widget.alCambiar(filtro.copiarCon(busqueda: ''));
                        },
                      ),
              ),
              onChanged: (valor) =>
                  widget.alCambiar(filtro.copiarCon(busqueda: valor)),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                if (widget.mostrarEstado)
                  _menu<String>(
                    etiqueta: 'Estado',
                    valor: filtro.estado,
                    opciones: {
                      FiltroSolicitudes.valorTodos: 'Todos',
                      ...TextosTicket.estadosVisibles,
                    },
                    alElegir: (valor) =>
                        widget.alCambiar(filtro.copiarCon(estado: valor)),
                    ancho: anchoDeMenu,
                  ),
                _menu<String>(
                  etiqueta: 'Categoría',
                  valor: filtro.categoria,
                  opciones: {
                    FiltroSolicitudes.valorTodos: 'Todas',
                    ...CatalogoCategorias.nombres,
                  },
                  alElegir: (valor) =>
                      widget.alCambiar(filtro.copiarCon(categoria: valor)),
                  ancho: anchoDeMenu,
                ),
                _menu<RangoDeFechas>(
                  etiqueta: 'Fecha',
                  valor: filtro.rango,
                  opciones: FiltroSolicitudes.rangosVisibles,
                  alElegir: (valor) =>
                      widget.alCambiar(filtro.copiarCon(rango: valor)),
                  ancho: anchoDeMenu,
                ),
                _menu<OrdenDeSolicitudes>(
                  etiqueta: 'Orden',
                  valor: filtro.orden,
                  opciones: FiltroSolicitudes.ordenesVisibles,
                  alElegir: (valor) =>
                      widget.alCambiar(filtro.copiarCon(orden: valor)),
                  ancho: anchoDeMenu,
                ),
              ],
            ),
            if (filtro.hayFiltrosActivos)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: TextButton.icon(
                  onPressed: () {
                    _controladorDeBusqueda.clear();
                    widget.alCambiar(
                      const FiltroSolicitudes().copiarCon(orden: filtro.orden),
                    );
                  },
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                  label: const Text('Quitar filtros'),
                ),
              ),
          ],
        );
      },
    );
  }
}