import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/tema_app.dart';

/// Etiqueta roja que marca una solicitud eliminada.
class EtiquetaEliminada extends StatelessWidget {
  const EtiquetaEliminada({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;

    return Container(
      padding: const EdgeInsets.fromLTRB(7, 4, 10, 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.delete_outline, size: 13, color: color),
          const SizedBox(width: 5),
          Text('ELIMINADA', style: EstiloHud.etiqueta(color, tamano: 10.5)),
        ],
      ),
    );
  }
}