import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/movimiento.dart';

/// Muestra un número que sube contando desde el valor anterior.
class ContadorAnimado extends StatelessWidget {
  final int valor;
  final TextStyle? estilo;

  const ContadorAnimado({super.key, required this.valor, this.estilo});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: valor.toDouble()),
      duration: Movimiento.duracion(context, Movimiento.lento),
      curve: Movimiento.curva,
      builder: (contexto, valorActual, _) {
        return Text('${valorActual.round()}', style: estilo);
      },
    );
  }
}