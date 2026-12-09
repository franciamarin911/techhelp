import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:techhelp/services/catalogo_categorias.dart';
import 'package:techhelp/utils/filtro_solicitudes.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/textos_ticket.dart';

/// Buscador, chips de estado y menús compactos de categoría, fecha y orden.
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

  @override
  Widget build(BuildContext context) {
    final filtro = widget.filtro;
    final colores = context.coloresTechhelp;

    final opcionesDeEstado = <String, String>{
      FiltroSolicitudes.valorTodos: 'Todos',
      ...TextosTicket.estadosVisibles,
    };

    return LayoutBuilder(
      builder: (contexto, restricciones) {
        final esAncho = restricciones.maxWidth >= 640;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controladorDeBusqueda,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: esAncho
                    ? 'Buscar por título, descripción o ubicación'
                    : 'Buscar solicitud',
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
            if (widget.mostrarEstado) ...[
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final opcion in opcionesDeEstado.entries) ...[
                      _ChipDeEstado(
                        texto: opcion.value,
                        color: opcion.key == FiltroSolicitudes.valorTodos
                            ? colores.acento
                            : colores.paraEstado(opcion.key).texto,
                        conPunto: opcion.key != FiltroSolicitudes.valorTodos,
                        elegido: filtro.estado == opcion.key,
                        alTocar: () =>
                            widget.alCambiar(filtro.copiarCon(estado: opcion.key)),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _PildoraDeMenu<String>(
                  icono: Icons.category_outlined,
                  titulo: 'Categoría',
                  valor: filtro.categoria,
                  valorPorDefecto: FiltroSolicitudes.valorTodos,
                  opciones: {
                    FiltroSolicitudes.valorTodos: 'Todas las categorías',
                    ...CatalogoCategorias.nombres,
                  },
                  alElegir: (valor) =>
                      widget.alCambiar(filtro.copiarCon(categoria: valor)),
                ),
                _PildoraDeMenu<RangoDeFechas>(
                  icono: Icons.event_outlined,
                  titulo: 'Fecha',
                  valor: filtro.rango,
                  valorPorDefecto: RangoDeFechas.todas,
                  opciones: FiltroSolicitudes.rangosVisibles,
                  alElegir: (valor) =>
                      widget.alCambiar(filtro.copiarCon(rango: valor)),
                ),
                _PildoraDeMenu<OrdenDeSolicitudes>(
                  icono: Icons.swap_vert,
                  titulo: 'Orden',
                  valor: filtro.orden,
                  valorPorDefecto: OrdenDeSolicitudes.masRecientes,
                  mostrarSiempreElValor: true,
                  opciones: FiltroSolicitudes.ordenesVisibles,
                  alElegir: (valor) =>
                      widget.alCambiar(filtro.copiarCon(orden: valor)),
                ),
                if (filtro.hayFiltrosActivos)
                  TextButton.icon(
                    onPressed: () {
                      _controladorDeBusqueda.clear();
                      widget.alCambiar(
                        const FiltroSolicitudes().copiarCon(orden: filtro.orden),
                      );
                    },
                    icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                    label: const Text('Quitar filtros'),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Chip de un estado: con su color y un punto.
class _ChipDeEstado extends StatelessWidget {
  final String texto;
  final Color color;
  final bool conPunto;
  final bool elegido;
  final VoidCallback alTocar;

  const _ChipDeEstado({
    required this.texto,
    required this.color,
    required this.conPunto,
    required this.elegido,
    required this.alTocar,
  });

  @override
  Widget build(BuildContext context) {
    final colores = context.coloresTechhelp;

    return Semantics(
      button: true,
      selected: elegido,
      label: texto,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () {
          HapticFeedback.selectionClick();
          alTocar();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: elegido ? color.withValues(alpha: 0.18) : Colors.transparent,
            border: Border.all(
              color: elegido ? color : colores.borde,
              width: elegido ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (conPunto) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 7),
              ],
              Text(
                texto,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: elegido ? FontWeight.w700 : FontWeight.w500,
                  color: elegido ? color : colores.textoSecundario,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Botón compacto que abre un menú con las opciones.
class _PildoraDeMenu<T> extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final T valor;
  final T valorPorDefecto;
  final Map<T, String> opciones;
  final ValueChanged<T> alElegir;
  final bool mostrarSiempreElValor;

  const _PildoraDeMenu({
    required this.icono,
    required this.titulo,
    required this.valor,
    required this.valorPorDefecto,
    required this.opciones,
    required this.alElegir,
    this.mostrarSiempreElValor = false,
  });

  @override
  Widget build(BuildContext context) {
    final colores = context.coloresTechhelp;
    final esquema = Theme.of(context).colorScheme;

    final estaActivo = valor != valorPorDefecto && opciones.containsKey(valor);
    final texto = (estaActivo || mostrarSiempreElValor)
        ? (opciones[valor] ?? titulo)
        : titulo;
    final colorDelTexto = estaActivo ? esquema.primary : colores.textoSecundario;

    return PopupMenuButton<T>(
      tooltip: titulo,
      initialValue: opciones.containsKey(valor) ? valor : null,
      onSelected: alElegir,
      itemBuilder: (_) => [
        for (final opcion in opciones.entries)
          PopupMenuItem<T>(
            value: opcion.key,
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  child: opcion.key == valor
                      ? Icon(Icons.check, size: 18, color: esquema.primary)
                      : null,
                ),
                Flexible(child: Text(opcion.value)),
              ],
            ),
          ),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 240),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 9, 8, 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: estaActivo
                ? esquema.primary.withValues(alpha: 0.14)
                : colores.superficieTarjeta,
            border: Border.all(
              color: estaActivo ? esquema.primary : colores.borde,
              width: estaActivo ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icono, size: 18, color: colorDelTexto),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  texto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: estaActivo ? FontWeight.w700 : FontWeight.w500,
                    color: colorDelTexto,
                  ),
                ),
              ),
              Icon(Icons.arrow_drop_down, size: 20, color: colorDelTexto),
            ],
          ),
        ),
      ),
    );
  }
}