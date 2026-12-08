import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/tema_app.dart';

/// Panel de cristal: degradado translúcido, borde fino, desenfoque opcional
/// y dos marcas de acento en los bordes, como un panel de control.
class PanelCristal extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  /// El desenfoque real cuesta más en el celular: úsalo en pocos paneles.
  final bool conDesenfoque;
  final double radio;

  const PanelCristal({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.conDesenfoque = true,
    this.radio = 18,
  });

  @override
  Widget build(BuildContext context) {
    final colores = context.coloresTechhelp;
    final forma = BorderRadius.circular(radio);

    Widget panel = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: forma,
        border: Border.all(color: colores.borde),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colores.cristalBrillo, colores.superficieTarjeta],
        ),
      ),
      child: child,
    );

    if (conDesenfoque) {
      panel = ClipRRect(
        borderRadius: forma,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: panel,
        ),
      );
    }

    return CustomPaint(
      foregroundPainter: _PintorDeMarcas(color: colores.acento, radio: radio),
      child: panel,
    );
  }
}

class _PintorDeMarcas extends CustomPainter {
  final Color color;
  final double radio;

  const _PintorDeMarcas({required this.color, required this.radio});

  @override
  void paint(Canvas lienzo, Size tamano) {
    final pincel = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const largo = 26.0;

    lienzo.drawLine(Offset(radio, 1), Offset(radio + largo, 1), pincel);
    lienzo.drawLine(
      Offset(tamano.width - radio - largo, tamano.height - 1),
      Offset(tamano.width - radio, tamano.height - 1),
      pincel,
    );
  }

  @override
  bool shouldRepaint(_PintorDeMarcas anterior) {
    return anterior.color != color || anterior.radio != radio;
  }
}