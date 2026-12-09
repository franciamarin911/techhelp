import 'package:material_ui/material_ui.dart';
import 'package:techhelp/widgets/fondo_hud.dart';

/// Cuando es true, la app usa todo el ancho de la ventana.
final ValueNotifier<bool> usarAnchoCompleto = ValueNotifier<bool>(false);

/// Avisa a las listas cuando una pantalla (no un menú) se abre encima.
final RouteObserver<PageRoute<dynamic>> observadorDeRutas =
    RouteObserver<PageRoute<dynamic>>();

const double _anchoDeColumna = 760;
const double _anchoDeColumnaAmplia = 1120;

/// Las listas piden más ancho mientras son la pantalla visible.
class AnchoAmplio {
  AnchoAmplio._();

  static final ValueNotifier<bool> activo = ValueNotifier<bool>(false);
  static final Set<Object> _duenos = {};

  static void anunciar(Object dueno, bool visible) {
    if (visible) {
      _duenos.add(dueno);
    } else {
      _duenos.remove(dueno);
    }
    _actualizar();
  }

  static void retirar(Object dueno) {
    _duenos.remove(dueno);
    _actualizar();
  }

  static void _actualizar() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      activo.value = _duenos.isNotEmpty;
    });
  }
}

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
          child: ListenableBuilder(
            listenable: Listenable.merge([usarAnchoCompleto, AnchoAmplio.activo]),
            builder: (contexto, _) {
              final double ancho = usarAnchoCompleto.value
                  ? double.infinity
                  : (AnchoAmplio.activo.value
                      ? _anchoDeColumnaAmplia
                      : _anchoDeColumna);

              return Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: ancho),
                  child: child,
                ),
              );
            },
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