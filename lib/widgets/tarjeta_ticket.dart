import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/services/cache_portadas.dart';
import 'package:techhelp/utils/formato_fechas.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/textos_ticket.dart';
import 'package:techhelp/widgets/esqueletos.dart';
import 'package:techhelp/widgets/etiqueta_eliminada.dart';
import 'package:techhelp/widgets/etiqueta_estado.dart';
import 'package:techhelp/widgets/panel_cristal.dart';
import 'package:techhelp/widgets/presionable.dart';

/// Tarjeta que resume una solicitud: foto principal, estado y datos clave.
class TarjetaTicket extends StatelessWidget {
  final Ticket ticket;

  /// Se ejecuta al tocar la tarjeta. Si es null, la tarjeta no es tocable.
  final VoidCallback? alTocar;

  const TarjetaTicket({super.key, required this.ticket, this.alTocar});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: CachePortadas.cambios,
      builder: (contexto, valor, hijo) {
        CachePortadas.pedir(ticket.id);
        return _construir(contexto, CachePortadas.de(ticket.id));
      },
    );
  }

  Widget _construir(BuildContext context, PortadaTicket? portada) {
    final colores = context.coloresTechhelp;
    final estiloSecundario = TextStyle(
      fontSize: 13,
      color: colores.textoSecundario,
    );

    return Presionable(
      activo: alTocar != null,
      // Sin desenfoque en las listas para que el desplazamiento sea fluido.
      child: PanelCristal(
        conDesenfoque: false,
        padding: EdgeInsets.zero,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: alTocar == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    alTocar!();
                  },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Opacity(
                opacity: ticket.estaEliminado ? 0.78 : 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (portada != null) _construirPortada(context, portada),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  TextosTicket.categoria(ticket.categoria)
                                      .toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: EstiloHud.etiqueta(
                                    colores.acento,
                                    tamano: 10.5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (ticket.estaEliminado) ...[
                                const EtiquetaEliminada(),
                                const SizedBox(width: 6),
                              ],
                              EtiquetaEstado(estado: ticket.estado),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            ticket.titulo,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            ticket.ubicacion,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: estiloSecundario,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Prioridad ${TextosTicket.prioridad(ticket.prioridad).toLowerCase()} · '
                            '${FormatoFechas.fechaYHora(ticket.creadoEn)}',
                            style: estiloSecundario,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _construirPortada(BuildContext context, PortadaTicket portada) {
    final colores = context.coloresTechhelp;

    return AspectRatio(
      aspectRatio: 16 / 7,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            portada.urlDePortada,
            fit: BoxFit.cover,
            loadingBuilder: (contexto, imagen, progreso) {
              if (progreso == null) return imagen;
              return const CajaEsqueleto(alto: double.infinity, radio: 0);
            },
            errorBuilder: (contexto, error, traza) => Container(
              color: colores.superficieSuave,
              child: Icon(
                Icons.image_not_supported_outlined,
                color: colores.textoSecundario,
              ),
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.center,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black45],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: 10,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.photo_library_outlined,
                    size: 13,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${portada.cantidad}',
                    style: EstiloHud.etiqueta(Colors.white, tamano: 11),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}