import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/textos_ticket.dart';

/// Indicador de estado: punto con brillo y el nombre en letra de panel.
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
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colores.texto.withValues(alpha: 0.45)),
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
              boxShadow: [
                BoxShadow(
                  color: colores.texto.withValues(alpha: 0.7),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          AnimatedDefaultTextStyle(
            duration: duracion,
            style: EstiloHud.etiqueta(colores.texto, tamano: 10.5),
            child: Text(TextosTicket.estado(estado).toUpperCase()),
          ),
        ],
      ),
    );
  }
}