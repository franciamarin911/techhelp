import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/utils/formato_fechas.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/textos_ticket.dart';
import 'package:techhelp/widgets/etiqueta_estado.dart';
import 'package:techhelp/widgets/panel_cristal.dart';
import 'package:techhelp/widgets/presionable.dart';

/// Tarjeta que resume una solicitud dentro de una lista.
class TarjetaTicket extends StatelessWidget {
  final Ticket ticket;

  /// Se ejecuta al tocar la tarjeta. Si es null, la tarjeta no es tocable.
  final VoidCallback? alTocar;

  const TarjetaTicket({super.key, required this.ticket, this.alTocar});

  @override
  Widget build(BuildContext context) {
    final colores = context.coloresTechhelp;
    final estiloSecundario = TextStyle(
      fontSize: 13,
      color: colores.textoSecundario,
    );
    final codigo = ticket.id.length >= 6
        ? ticket.id.substring(0, 6).toUpperCase()
        : ticket.id.toUpperCase();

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
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'ID $codigo',
                          style: EstiloHud.etiqueta(colores.acento, tamano: 10.5),
                        ),
                      ),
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
                    '${TextosTicket.categoria(ticket.categoria)} · '
                    '${ticket.ubicacion}',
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
          ),
        ),
      ),
    );
  }
}