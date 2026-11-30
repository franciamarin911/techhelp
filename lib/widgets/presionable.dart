import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/movimiento.dart';

/// Envuelve un elemento y lo "hunde" ligeramente mientras se toca.
/// No captura el toque: el elemento de adentro sigue haciendo su trabajo.
class Presionable extends StatefulWidget {
  final Widget child;
  final bool activo;

  const Presionable({super.key, required this.child, this.activo = true});

  @override
  State<Presionable> createState() => _EstadoPresionable();
}

class _EstadoPresionable extends State<Presionable> {
  bool _estaPresionado = false;

  void _cambiarEstado(bool presionado) {
    if (!widget.activo || _estaPresionado == presionado) return;
    setState(() => _estaPresionado = presionado);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _cambiarEstado(true),
      onPointerUp: (_) => _cambiarEstado(false),
      onPointerCancel: (_) => _cambiarEstado(false),
      child: AnimatedScale(
        scale: _estaPresionado ? 0.98 : 1.0,
        duration: Movimiento.duracion(context, Movimiento.rapido),
        curve: Movimiento.curva,
        child: widget.child,
      ),
    );
  }
}