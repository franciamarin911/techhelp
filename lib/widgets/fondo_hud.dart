import 'dart:math' as matematicas;

import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/utils/tema_app.dart';

/// Fondo de toda la app: degradado, rejilla, resplandores y una línea de
/// barrido muy suave. Se detiene si la persona pidió quitar animaciones.
class FondoHud extends StatefulWidget {
  const FondoHud({super.key});

  @override
  State<FondoHud> createState() => _EstadoFondoHud();
}

class _EstadoFondoHud extends State<FondoHud>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controlador;

  @override
  void initState() {
    super.initState();
    _controlador = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 50),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Movimiento.estanReducidas(context)) {
      _controlador.stop();
    } else if (!_controlador.isAnimating) {
      _controlador.repeat();
    }
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colores = context.coloresTechhelp;
    final esOscuro = Theme.of(context).brightness == Brightness.dark;

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controlador,
        builder: (contexto, _) => CustomPaint(
          size: Size.infinite,
          painter: _PintorHud(
            progreso: _controlador.value,
            esOscuro: esOscuro,
            acento: colores.acento,
            acentoSecundario: colores.acentoSecundario,
          ),
        ),
      ),
    );
  }
}

class _PintorHud extends CustomPainter {
  final double progreso;
  final bool esOscuro;
  final Color acento;
  final Color acentoSecundario;

  const _PintorHud({
    required this.progreso,
    required this.esOscuro,
    required this.acento,
    required this.acentoSecundario,
  });

  void _dibujarOrbe(Canvas lienzo, Offset centro, double radio, Color color) {
    final pincel = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: centro, radius: radio));
    lienzo.drawCircle(centro, radio, pincel);
  }

  @override
  void paint(Canvas lienzo, Size tamano) {
    final area = Offset.zero & tamano;

    // 1. Degradado base.
    lienzo.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: esOscuro
              ? const [Color(0xFF040A14), Color(0xFF071326), Color(0xFF050B17)]
              : const [Color(0xFFF3F8FE), Color(0xFFE4EFFA), Color(0xFFEFF2FC)],
        ).createShader(area),
    );

    // 2. Resplandores que se mueven despacio.
    final giro = progreso * 2 * matematicas.pi;
    final lado = tamano.longestSide;
    _dibujarOrbe(
      lienzo,
      Offset(
        tamano.width * (0.18 + 0.05 * matematicas.sin(giro)),
        tamano.height * (0.12 + 0.04 * matematicas.cos(giro)),
      ),
      lado * 0.45,
      acento.withValues(alpha: esOscuro ? 0.20 : 0.22),
    );
    _dibujarOrbe(
      lienzo,
      Offset(
        tamano.width * (0.88 - 0.05 * matematicas.cos(giro)),
        tamano.height * (0.85 + 0.04 * matematicas.sin(giro)),
      ),
      lado * 0.5,
      acentoSecundario.withValues(alpha: esOscuro ? 0.18 : 0.16),
    );

    // 3. Rejilla.
    final pincelDeLineas = Paint()
      ..color = (esOscuro ? const Color(0xFF67E8F9) : const Color(0xFF0E7490))
          .withValues(alpha: esOscuro ? 0.05 : 0.07)
      ..strokeWidth = 1;
    const separacion = 44.0;
    for (var x = 0.0; x <= tamano.width; x += separacion) {
      lienzo.drawLine(Offset(x, 0), Offset(x, tamano.height), pincelDeLineas);
    }
    for (var y = 0.0; y <= tamano.height; y += separacion) {
      lienzo.drawLine(Offset(0, y), Offset(tamano.width, y), pincelDeLineas);
    }

    // 4. Línea de barrido.
    const alto = 140.0;
    final posicion = (tamano.height + alto) * ((progreso * 4) % 1) - alto;
    final banda = Rect.fromLTWH(0, posicion, tamano.width, alto);
    lienzo.drawRect(
      banda,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            acento.withValues(alpha: 0),
            acento.withValues(alpha: esOscuro ? 0.06 : 0.05),
            acento.withValues(alpha: 0),
          ],
        ).createShader(banda),
    );
  }

  @override
  bool shouldRepaint(_PintorHud anterior) {
    return anterior.progreso != progreso ||
        anterior.esOscuro != esOscuro ||
        anterior.acento != acento ||
        anterior.acentoSecundario != acentoSecundario;
  }
}