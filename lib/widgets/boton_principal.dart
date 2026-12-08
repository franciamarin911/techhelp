import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/widgets/presionable.dart';

/// Botón principal con resplandor: cambia a un círculo de carga y luego a
/// una palomita.
class BotonPrincipal extends StatelessWidget {
  final String texto;
  final VoidCallback? alPresionar;
  final bool estaCargando;
  final bool mostrarExito;
  final IconData? icono;

  const BotonPrincipal({
    super.key,
    required this.texto,
    required this.alPresionar,
    this.estaCargando = false,
    this.mostrarExito = false,
    this.icono,
  });

  @override
  Widget build(BuildContext context) {
    final estaOcupado = estaCargando || mostrarExito;
    final colorPrimario = Theme.of(context).colorScheme.primary;

    return Presionable(
      activo: alPresionar != null && !estaOcupado,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: alPresionar == null
              ? const []
              : [
                  BoxShadow(
                    color: colorPrimario.withValues(alpha: 0.30),
                    blurRadius: 18,
                    spreadRadius: -4,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: FilledButton(
          // Mientras está ocupado ignora los toques, pero conserva su color.
          onPressed: estaOcupado ? () {} : alPresionar,
          child: AnimatedSwitcher(
            duration: Movimiento.duracion(context, Movimiento.normal),
            child: _construirContenido(context),
          ),
        ),
      ),
    );
  }

  Widget _construirContenido(BuildContext context) {
    final colorDelContenido = Theme.of(context).colorScheme.onPrimary;

    if (mostrarExito) {
      return Icon(
        Icons.check_rounded,
        key: const ValueKey('exito'),
        color: colorDelContenido,
      );
    }

    if (estaCargando) {
      return SizedBox(
        key: const ValueKey('cargando'),
        height: 22,
        width: 22,
        child: CircularProgressIndicator(
          strokeWidth: 3,
          color: colorDelContenido,
        ),
      );
    }

    return Row(
      key: const ValueKey('texto'),
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icono != null) ...[Icon(icono, size: 20), const SizedBox(width: 8)],
        Text(texto),
      ],
    );
  }
}