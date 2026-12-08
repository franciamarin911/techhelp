import 'package:material_ui/material_ui.dart';
import 'package:techhelp/widgets/fondo_hud.dart';

/// Cuando es true, la app usa todo el ancho de la ventana.
final ValueNotifier<bool> usarAnchoCompleto = ValueNotifier<bool>(false);

const double _anchoDeColumna = 760;

/// Envuelve toda la app: pone el fondo y limita el ancho en pantallas grandes.
class MarcoResponsivo extends StatelessWidget {
  final Widget child;

  const MarcoResponsivo({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: FondoHud()),
        Positioned.fill(
          child: ValueListenableBuilder<bool>(
            valueListenable: usarAnchoCompleto,
            builder: (contexto, anchoCompleto, _) => Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: anchoCompleto ? double.infinity : _anchoDeColumna,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Centra una pantalla que se abre desde el escritorio del administrador.
class PantallaCentrada extends StatelessWidget {
  final Widget child;

  const PantallaCentrada({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _anchoDeColumna),
        child: child,
      ),
    );
  }
}