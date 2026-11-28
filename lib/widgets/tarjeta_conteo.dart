import 'package:material_ui/material_ui.dart';

/// Tarjeta pequeña que muestra un título y una cantidad.
/// Ejemplo: "Pendientes" con el número 4.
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
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$cantidad',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: colorDelNumero,
              ),
            ),
          ],
        ),
      ),
    );
  }
}