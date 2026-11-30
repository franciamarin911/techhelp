import 'package:material_ui/material_ui.dart';
import 'package:techhelp/screens/pantalla_raiz.dart';
import 'package:techhelp/services/controlador_tema.dart';
import 'package:techhelp/utils/tema_app.dart';

class AplicacionTechhelp extends StatelessWidget {
  const AplicacionTechhelp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controladorTema,
      builder: (contexto, _) {
        return MaterialApp(
          title: 'TECHHELP',
          debugShowCheckedModeBanner: false,
          theme: TemaApp.temaClaro,
          darkTheme: TemaApp.temaOscuro,
          themeMode: controladorTema.modo,
          themeAnimationDuration: const Duration(milliseconds: 250),
          home: const PantallaRaiz(),
        );
      },
    );
  }
}