import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/utils/tema_app.dart';

/// Un tramo de la barra: cuántos elementos y de qué color.
class SegmentoDeBarra {
  final int cantidad;
  final Color color;

  const SegmentoDeBarra({required this.cantidad, required this.color});
}

/// Barra horizontal que se llena de izquierda a derecha, repartida
/// proporcionalmente entre sus segmentos.
class BarraDistribucion extends StatelessWidget {
  final List<SegmentoDeBarra> segmentos;

  const BarraDistribucion({super.key, required this.segmentos});

  @override
  Widget build(BuildContext context) {
    final total = segmentos.fold<int>(0, (suma, s) => suma + s.cantidad);

    return LayoutBuilder(
      builder: (contexto, restricciones) {
        final anchoDisponible = restricciones.maxWidth;

        return ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: Container(
            height: 10,
            width: anchoDisponible,
            color: context.coloresTechhelp.superficieSuave,
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: Movimiento.duracion(context, Movimiento.lento),
              curve: Movimiento.curva,
              builder: (contexto, progreso, _) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (total > 0)
                      for (final segmento in segmentos)
                        if (segmento.cantidad > 0)
                          SizedBox(
                            height: 10,
                            width: anchoDisponible *
                                (segmento.cantidad / total) *
                                progreso,
                            child: ColoredBox(color: segmento.color),
                          ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}