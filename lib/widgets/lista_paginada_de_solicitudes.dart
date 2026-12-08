import 'dart:math' as matematicas;

import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/utils/filtro_solicitudes.dart';
import 'package:techhelp/widgets/barra_de_filtros.dart';
import 'package:techhelp/widgets/entrada_escalonada.dart';
import 'package:techhelp/widgets/estados_de_pantalla.dart';
import 'package:techhelp/widgets/paginador.dart';

/// Lista de solicitudes con buscador, filtros, orden y páginas.
class ListaPaginadaDeSolicitudes extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controlador,
      builder: (contexto, _) {
        const tamano = FiltroSolicitudes.tamanoDePagina;
        final filtrados = controlador.filtro.aplicar(tickets);
        final totalDePaginas =
            filtrados.isEmpty ? 1 : (filtrados.length + tamano - 1) ~/ tamano;
        final pagina = matematicas.min(controlador.pagina, totalDePaginas - 1);
        final inicio = pagina * tamano;
        final visibles = filtrados.sublist(
          inicio,
          matematicas.min(inicio + tamano, filtrados.length),
        );

        return RefreshIndicator(
          onRefresh: alActualizar,
          child: ListView(
            // Al cambiar de página la lista vuelve al inicio.
            key: ValueKey('pagina-${controlador.saltos}'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              if (encabezado != null) ...[
                encabezado!,
                const SizedBox(height: 12),
              ],
              if (tickets.isNotEmpty) ...[
                BarraDeFiltros(
                  filtro: controlador.filtro,
                  alCambiar: controlador.cambiarFiltro,
                  mostrarEstado: mostrarFiltroDeEstado,
                ),
                const SizedBox(height: 16),
              ],
              if (tickets.isEmpty)
                EstadoVacio(
                  icono: Icons.inbox_outlined,
                  titulo: tituloSiNoHay,
                  detalle: detalleSiNoHay,
                )
              else if (visibles.isEmpty)
                const EstadoVacio(
                  icono: Icons.filter_alt_off_outlined,
                  titulo: 'Ninguna solicitud coincide.',
                  detalle: 'Cambia o quita los filtros.',
                )
              else ...[
                for (var posicion = 0; posicion < visibles.length; posicion++) ...[
                  EntradaEscalonada(
                    posicion: posicion,
                    child: constructorDeTarjeta(visibles[posicion]),
                  ),
                  const SizedBox(height: 12),
                ],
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
  }
}