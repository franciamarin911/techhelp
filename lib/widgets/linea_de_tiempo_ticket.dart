import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/utils/tema_app.dart';

/// Un paso del historial de una solicitud.
class PasoDeLinea {
  final String titulo;
  final String? detalle;
  final bool completado;

  const PasoDeLinea({
    required this.titulo,
    this.detalle,
    required this.completado,
  });
}

/// Historial vertical: creada, aceptada, en proceso, resuelta.
class LineaDeTiempoTicket extends StatelessWidget {
  final List<PasoDeLinea> pasos;

  const LineaDeTiempoTicket({super.key, required this.pasos});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var posicion = 0; posicion < pasos.length; posicion++)
          _FilaDePaso(
            paso: pasos[posicion],
            esElUltimo: posicion == pasos.length - 1,
          ),
      ],
    );
  }
}

class _FilaDePaso extends StatelessWidget {
  final PasoDeLinea paso;
  final bool esElUltimo;

  const _FilaDePaso({required this.paso, required this.esElUltimo});

  @override
  Widget build(BuildContext context) {
    final colores = context.coloresTechhelp;
    final esquema = Theme.of(context).colorScheme;
    final duracion = Movimiento.duracion(context, Movimiento.normal);
    final colorDelPaso = paso.completado ? esquema.primary : colores.borde;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: duracion,
                  margin: const EdgeInsets.only(top: 4),
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: colorDelPaso,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!esElUltimo)
                  Expanded(
                    child: AnimatedContainer(
                      duration: duracion,
                      width: 2,
                      color: colorDelPaso,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: esElUltimo ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    paso.titulo,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: paso.completado
                          ? esquema.onSurface
                          : colores.textoSecundario,
                    ),
                  ),
                  if (paso.detalle != null)
                    Text(
                      paso.detalle!,
                      style: TextStyle(
                        fontSize: 13,
                        color: colores.textoSecundario,
                      ),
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