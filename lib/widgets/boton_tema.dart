import 'package:material_ui/material_ui.dart';
import 'package:techhelp/services/controlador_tema.dart';

/// Botón (para la barra superior) que permite elegir el tema de la app.
class BotonTema extends StatelessWidget {
  const BotonTema({super.key});

  IconData _iconoSegunElModo(ThemeMode modo) {
    switch (modo) {
      case ThemeMode.light:
        return Icons.light_mode_outlined;
      case ThemeMode.dark:
        return Icons.dark_mode_outlined;
      case ThemeMode.system:
        return Icons.brightness_auto_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controladorTema,
      builder: (contexto, _) {
        return PopupMenuButton<ThemeMode>(
          tooltip: 'Cambiar tema',
          icon: Icon(_iconoSegunElModo(controladorTema.modo)),
          initialValue: controladorTema.modo,
          onSelected: controladorTema.cambiar,
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: ThemeMode.system,
              child: Text('Automático (sistema)'),
            ),
            PopupMenuItem(value: ThemeMode.light, child: Text('Claro')),
            PopupMenuItem(value: ThemeMode.dark, child: Text('Oscuro')),
          ],
        );
      },
    );
  }
}