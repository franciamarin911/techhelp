import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/widgets/contador_animado.dart';

/// Tarjeta con un título y una cantidad que sube animada.
class TarjetaConteo extends StatelessWidget {
  final String titulo;
  final int cantidad;
  final Color colorDelNumero;

  const TarjetaConteo({
    super.key,
    required this.titulo,
    required this.cantidad,
    required this.colorDelNumero,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: TextStyle(
                fontSize: 13,
                color: context.coloresTechhelp.textoSecundario,
              ),
            ),
            const SizedBox(height: 4),
            ContadorAnimado(
              valor: cantidad,
              estilo: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: colorDelNumero,
              ),
            ),
          ],
        ),
      ),
    );
  }
}