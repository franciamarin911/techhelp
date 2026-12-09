import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:techhelp/screens/pantalla_nueva_contrasena.dart';
import 'package:techhelp/screens/pantalla_raiz.dart';
import 'package:techhelp/services/controlador_tema.dart';
import 'package:techhelp/services/servicio_autenticacion.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/widgets/marco_responsivo.dart';

/// Permite abrir pantallas desde fuera de un widget (por ejemplo,
/// cuando llega un enlace del correo).
final GlobalKey<NavigatorState> llaveDelNavegador = GlobalKey<NavigatorState>();

class AplicacionTechhelp extends StatefulWidget {
  const AplicacionTechhelp({super.key});

  @override
  State<AplicacionTechhelp> createState() => _EstadoAplicacionTechhelp();
}

class _EstadoAplicacionTechhelp extends State<AplicacionTechhelp> {
  StreamSubscription<void>? _suscripcionDeRecuperacion;

  @override
  void initState() {
    super.initState();

    _suscripcionDeRecuperacion = ServicioAutenticacion
        .cuandoSeAbreEnlaceDeRecuperacion
        .listen((_) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _abrirPantallaDeNuevaContrasena(),
          );
          WidgetsBinding.instance.ensureVisualUpdate();
        });

    // En la web el aviso puede haber llegado antes de este punto.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _revisarEnlaceAlIniciar(),
    );
  }

  @override
  void dispose() {
    _suscripcionDeRecuperacion?.cancel();
    super.dispose();
  }

  Future<void> _revisarEnlaceAlIniciar() async {
    final debeAbrir =
        await ServicioAutenticacion.debeAbrirNuevaContrasenaAlIniciar();
    if (!debeAbrir || !mounted) return;
    _abrirPantallaDeNuevaContrasena();
  }

  void _abrirPantallaDeNuevaContrasena() {
    if (PantallaNuevaContrasena.estaAbierta) return;

    final navegador = llaveDelNavegador.currentState;
    if (navegador == null) return;

    navegador.push(
      MaterialPageRoute(builder: (_) => const PantallaNuevaContrasena()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controladorTema,
      builder: (contexto, _) {
        return MaterialApp(
          title: 'TECHHELP',
          debugShowCheckedModeBanner: false,
          navigatorKey: llaveDelNavegador,
          theme: TemaApp.temaClaro,
          darkTheme: TemaApp.temaOscuro,
          themeMode: controladorTema.modo,
          themeAnimationDuration: const Duration(milliseconds: 250),
          builder: (contexto, hijo) => MarcoResponsivo(child: hijo!),
          navigatorObservers: [observadorDeRutas],
          home: const PantallaRaiz(),
        );
      },
    );
  }
}
