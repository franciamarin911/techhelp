import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/widgets/presionable.dart';

/// Cada tipo de acción tiene su propio color.
enum TipoDeAccion {
  /// Cian: crear, guardar, editar.
  principal,

  /// Verde: tomar, resolver, restaurar.
  exito,

  /// Rojo: cancelar, eliminar.
  peligro,

  /// Ámbar: cambiar estado, liberar.
  aviso,

  /// Violeta: asignar, iniciar atención.
  especial,
}

/// Botón de color según la acción. Puede ser sólido o con borde.
class BotonDeAccion extends StatelessWidget {
  final String texto;
  final VoidCallback? alPresionar;
  final IconData? icono;
  final TipoDeAccion tipo;
  final bool estaCargando;
  final bool solido;

  const BotonDeAccion({
    super.key,
    required this.texto,
    required this.alPresionar,
    this.icono,
    this.tipo = TipoDeAccion.principal,
    this.estaCargando = false,
    this.solido = true,
  });

  static Color colorDe(BuildContext contexto, TipoDeAccion tipo) {
    final oscuro = Theme.of(contexto).brightness == Brightness.dark;

    switch (tipo) {
      case TipoDeAccion.principal:
        return Theme.of(contexto).colorScheme.primary;
      case TipoDeAccion.exito:
        return oscuro ? const Color(0xFF34D399) : const Color(0xFF059669);
      case TipoDeAccion.peligro:
        return oscuro ? const Color(0xFFFB7185) : const Color(0xFFDC2626);
      case TipoDeAccion.aviso:
        return oscuro ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
      case TipoDeAccion.especial:
        return oscuro ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED);
    }
  }

  /// Texto legible (claro u oscuro) sobre un fondo de ese color.
  static Color textoSobre(Color fondo) {
    return ThemeData.estimateBrightnessForColor(fondo) == Brightness.dark
        ? Colors.white
        : const Color(0xFF0B1220);
  }

  @override
  Widget build(BuildContext context) {
    final color = colorDe(context, tipo);
    final colorDelTexto = solido ? textoSobre(color) : color;
    final VoidCallback? accion =
        alPresionar == null ? null : (estaCargando ? () {} : alPresionar);

    final contenido = AnimatedSwitcher(
      duration: Movimiento.duracion(context, Movimiento.normal),
      child: estaCargando
          ? SizedBox(
              key: const ValueKey('cargando'),
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: colorDelTexto,
              ),
            )
          : Row(
              key: const ValueKey('texto'),
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icono != null) ...[
                  Icon(icono, size: 20),
                  const SizedBox(width: 8),
                ],
                Flexible(child: Text(texto, textAlign: TextAlign.center)),
              ],
            ),
    );

    final boton = solido
        ? FilledButton(
            onPressed: accion,
            style: FilledButton.styleFrom(
              backgroundColor: color,
              foregroundColor: colorDelTexto,
              disabledBackgroundColor: color.withValues(alpha: 0.35),
            ),
            child: contenido,
          )
        : OutlinedButton(
            onPressed: accion,
            style: OutlinedButton.styleFrom(
              foregroundColor: color,
              backgroundColor: color.withValues(alpha: 0.10),
              side: BorderSide(color: color.withValues(alpha: 0.85), width: 1.5),
            ),
            child: contenido,
          );

    return Presionable(
      activo: accion != null && !estaCargando,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: solido && accion != null
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.28),
                    blurRadius: 16,
                    spreadRadius: -4,
                    offset: const Offset(0, 4),
                  ),
                ]
              : const [],
        ),
        child: boton,
      ),
    );
  }
}