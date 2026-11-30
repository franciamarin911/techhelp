import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/utils/tema_app.dart';

/// Control segmentado: varias opciones en una fila y una sola elegida.
class SelectorSegmentado<T> extends StatelessWidget {
  final Map<T, String> opciones;
  final T valorElegido;
  final ValueChanged<T>? alElegir;

  const SelectorSegmentado({
    super.key,
    required this.opciones,
    required this.valorElegido,
    required this.alElegir,
  });

  @override
  Widget build(BuildContext context) {
    final colores = context.coloresTechhelp;
    final duracion = Movimiento.duracion(context, Movimiento.normal);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colores.superficieSuave,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final opcion in opciones.entries)
            Expanded(
              child: Semantics(
                button: true,
                selected: opcion.key == valorElegido,
                label: opcion.value,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: alElegir == null
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          alElegir!(opcion.key);
                        },
                  child: AnimatedContainer(
                    duration: duracion,
                    curve: Movimiento.curva,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: opcion.key == valorElegido
                          ? colores.superficieTarjeta
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: AnimatedDefaultTextStyle(
                      duration: duracion,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: opcion.key == valorElegido
                            ? Theme.of(context).colorScheme.onSurface
                            : colores.textoSecundario,
                      ),
                      child: Text(opcion.value),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Chips para elegir una opción entre varias (por ejemplo, la categoría).
class ChipsDeOpciones<T> extends StatelessWidget {
  final Map<T, String> opciones;
  final T? valorElegido;
  final ValueChanged<T>? alElegir;

  const ChipsDeOpciones({
    super.key,
    required this.opciones,
    required this.valorElegido,
    required this.alElegir,
  });

  @override
  Widget build(BuildContext context) {
    final colores = context.coloresTechhelp;
    final esquema = Theme.of(context).colorScheme;
    final duracion = Movimiento.duracion(context, Movimiento.normal);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final opcion in opciones.entries)
          Semantics(
            button: true,
            selected: opcion.key == valorElegido,
            label: opcion.value,
            child: InkWell(
              borderRadius: BorderRadius.circular(99),
              onTap: alElegir == null
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      alElegir!(opcion.key);
                    },
              child: AnimatedContainer(
                duration: duracion,
                curve: Movimiento.curva,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: opcion.key == valorElegido
                      ? esquema.primary
                      : colores.superficieTarjeta,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: opcion.key == valorElegido
                        ? esquema.primary
                        : esquema.outline,
                  ),
                ),
                child: AnimatedDefaultTextStyle(
                  duration: duracion,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: opcion.key == valorElegido
                        ? esquema.onPrimary
                        : colores.textoSecundario,
                  ),
                  child: Text(opcion.value),
                ),
              ),
            ),
          ),
      ],
    );
  }
}