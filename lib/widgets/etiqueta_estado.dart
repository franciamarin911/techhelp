import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/textos_ticket.dart';

/// Etiqueta con punto de color y el nombre del estado.
/// Siempre lleva texto (nunca solo color) y cambia con una transición suave.
class EtiquetaEstado extends StatelessWidget {
  final String estado;

  const EtiquetaEstado({super.key, required this.estado});

  @override
  Widget build(BuildContext context) {
    final colores = context.coloresTechhelp.paraEstado(estado);
    final duracion = Movimiento.duracion(context, Movimiento.normal);

    return AnimatedContainer(
      duration: duracion,
      padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
      decoration: BoxDecoration(
        color: colores.fondo,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: duracion,
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: colores.texto,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          AnimatedDefaultTextStyle(
            duration: duracion,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colores.texto,
            ),
            child: Text(TextosTicket.estado(estado)),
          ),
        ],
      ),
    );
  }
}