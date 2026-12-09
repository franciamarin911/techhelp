import 'dart:math' as matematicas;

import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/services/cache_portadas.dart';
import 'package:techhelp/utils/filtro_solicitudes.dart';
import 'package:techhelp/widgets/barra_de_filtros.dart';
import 'package:techhelp/widgets/entrada_escalonada.dart';
import 'package:techhelp/widgets/estados_de_pantalla.dart';
import 'package:techhelp/widgets/marco_responsivo.dart';
import 'package:techhelp/widgets/paginador.dart';

/// Lista de solicitudes con buscador, filtros, orden y páginas.
/// En pantallas anchas muestra las tarjetas en dos columnas.
class ListaPaginadaDeSolicitudes extends StatefulWidget {
  final ControladorDeLista controlador;
  final List<Ticket> tickets;
  final Future<void> Function() alActualizar;
  final Widget Function(Ticket ticket) constructorDeTarjeta;
  final String tituloSiNoHay;
  final String? detalleSiNoHay;
  final bool mostrarFiltroDeEstado;

  /// Contenido que va arriba del buscador (saludo, conteos...).
  final Widget? encabezado;

  const ListaPaginadaDeSolicitudes({
    super.key,
    required this.controlador,
    required this.tickets,
    required this.alActualizar,
    required this.constructorDeTarjeta,
    required this.tituloSiNoHay,
    this.detalleSiNoHay,
    this.mostrarFiltroDeEstado = true,
    this.encabezado,
  });

  @override
  State<ListaPaginadaDeSolicitudes> createState() =>
      _EstadoListaPaginadaDeSolicitudes();
}

class _EstadoListaPaginadaDeSolicitudes
    extends State<ListaPaginadaDeSolicitudes> with RouteAware {
  PageRoute<dynamic>? _ruta;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ruta = ModalRoute.of(context);
    if (ruta is PageRoute<dynamic> && ruta != _ruta) {
      if (_ruta != null) observadorDeRutas.unsubscribe(this);
      _ruta = ruta;
      observadorDeRutas.subscribe(this, ruta);
    }
  }

  @override
  void didPush() => AnchoAmplio.anunciar(this, true);

  @override
  void didPopNext() => AnchoAmplio.anunciar(this, true);

  @override
  void didPushNext() => AnchoAmplio.anunciar(this, false);

  @override
  void dispose() {
    observadorDeRutas.unsubscribe(this);
    AnchoAmplio.retirar(this);
    super.dispose();
  }

  Future<void> _alDeslizar() async {
    CachePortadas.invalidar();
    await widget.alActualizar();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controlador,
      builder: (contexto, _) {
        const tamano = FiltroSolicitudes.tamanoDePagina;
        final controlador = widget.controlador;
        final filtrados = controlador.filtro.aplicar(widget.tickets);
        final totalDePaginas =
            filtrados.isEmpty ? 1 : (filtrados.length + tamano - 1) ~/ tamano;
        final pagina = matematicas.min(controlador.pagina, totalDePaginas - 1);
        final inicio = pagina * tamano;
        final visibles = filtrados.sublist(
          inicio,
          matematicas.min(inicio + tamano, filtrados.length),
        );

        return LayoutBuilder(
          builder: (contexto, restricciones) {
            final dosColumnas = restricciones.maxWidth >= 720;
            final anchoDeColumna = (restricciones.maxWidth - 40 - 16) / 2;

            return RefreshIndicator(
              onRefresh: _alDeslizar,
              child: ListView(
                // Al cambiar de página la lista vuelve al inicio.
                key: ValueKey('pagina-${controlador.saltos}'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  if (widget.encabezado != null) ...[
                    widget.encabezado!,
                    const SizedBox(height: 12),
                  ],
                  if (widget.tickets.isNotEmpty) ...[
                    BarraDeFiltros(
                      filtro: controlador.filtro,
                      alCambiar: controlador.cambiarFiltro,
                      mostrarEstado: widget.mostrarFiltroDeEstado,
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (widget.tickets.isEmpty)
                    EstadoVacio(
                      icono: Icons.inbox_outlined,
                      titulo: widget.tituloSiNoHay,
                      detalle: widget.detalleSiNoHay,
                    )
                  else if (visibles.isEmpty)
                    const EstadoVacio(
                      icono: Icons.filter_alt_off_outlined,
                      titulo: 'Ninguna solicitud coincide.',
                      detalle: 'Cambia o quita los filtros.',
                    )
                  else ...[
                    if (dosColumnas)
                      Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: [
                          for (var posicion = 0;
                              posicion < visibles.length;
                              posicion++)
                            SizedBox(
                              width: anchoDeColumna,
                              child: EntradaEscalonada(
                                posicion: posicion,
                                child: widget.constructorDeTarjeta(
                                  visibles[posicion],
                                ),
                              ),
                            ),
                        ],
                      )
                    else
                      for (var posicion = 0;
                          posicion < visibles.length;
                          posicion++) ...[
                        EntradaEscalonada(
                          posicion: posicion,
                          child: widget.constructorDeTarjeta(visibles[posicion]),
                        ),
                        const SizedBox(height: 12),
                      ],
                    const SizedBox(height: 4),
                    Paginador(
                      paginaActual: pagina,
                      totalDeElementos: filtrados.length,
                      tamanoDePagina: tamano,
                      alCambiarPagina: controlador.irAPagina,
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}