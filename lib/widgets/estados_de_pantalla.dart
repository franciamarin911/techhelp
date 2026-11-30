import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/tema_app.dart';

/// Mensaje de error con botón para reintentar.
class EstadoDeError extends StatelessWidget {
  final String mensaje;
  final VoidCallback alReintentar;

  const EstadoDeError({
    super.key,
    required this.mensaje,
    required this.alReintentar,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 48,
              color: context.coloresTechhelp.textoSecundario,
            ),
            const SizedBox(height: 12),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: alReintentar,
              style: FilledButton.styleFrom(minimumSize: const Size(180, 52)),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mensaje para listas sin elementos.
class EstadoVacio extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String? detalle;

  const EstadoVacio({
    super.key,
    required this.icono,
    required this.titulo,
    this.detalle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 48, 32, 32),
      child: Column(
        children: [
          Icon(
            icono,
            size: 56,
            color: context.coloresTechhelp.textoSecundario,
          ),
          const SizedBox(height: 12),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          if (detalle != null) ...[
            const SizedBox(height: 4),
            Text(
              detalle!,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.coloresTechhelp.textoSecundario),
            ),
          ],
        ],
      ),
    );
  }
}