import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/utils/tema_app.dart';

/// Caja gris que "respira" suavemente mientras algo carga.
class CajaEsqueleto extends StatefulWidget {
  final double alto;
  final double? ancho;
  final double radio;

  const CajaEsqueleto({
    super.key,
    required this.alto,
    this.ancho,
    this.radio = 10,
  });

  @override
  State<CajaEsqueleto> createState() => _EstadoCajaEsqueleto();
}

class _EstadoCajaEsqueleto extends State<CajaEsqueleto>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controlador = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat(reverse: true);

  late final Animation<double> _opacidad = Tween<double>(
    begin: 0.45,
    end: 1.0,
  ).animate(CurvedAnimation(parent: _controlador, curve: Curves.easeInOut));

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final caja = Container(
      height: widget.alto,
      width: widget.ancho,
      decoration: BoxDecoration(
        color: context.coloresTechhelp.superficieSuave,
        borderRadius: BorderRadius.circular(widget.radio),
      ),
    );

    if (Movimiento.estanReducidas(context)) return caja;

    return FadeTransition(opacity: _opacidad, child: caja);
  }
}

/// Imitación de una tarjeta de solicitud mientras se cargan los datos.
class TarjetaEsqueleto extends StatelessWidget {
  const TarjetaEsqueleto({super.key});

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CajaEsqueleto(alto: 18, ancho: 200),
            SizedBox(height: 12),
            CajaEsqueleto(alto: 12),
            SizedBox(height: 8),
            CajaEsqueleto(alto: 12, ancho: 140),
          ],
        ),
      ),
    );
  }
}

/// Varias tarjetas esqueleto una debajo de otra.
class EsqueletosDeTarjetas extends StatelessWidget {
  final int cantidad;

  const EsqueletosDeTarjetas({super.key, this.cantidad = 3});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: cantidad,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, _) => const TarjetaEsqueleto(),
    );
  }
}