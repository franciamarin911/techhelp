import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:techhelp/app.dart';
import 'package:techhelp/config/configuracion_supabase.dart';
import 'package:techhelp/services/controlador_tema.dart';
import 'package:techhelp/services/servicio_autenticacion.dart';

Future<void> main() async {
  // Necesario antes de usar plugins o código asíncrono al arrancar.
  WidgetsFlutterBinding.ensureInitialized();

  // Se guarda la dirección de apertura antes de que Supabase la procese.
  ServicioAutenticacion.recordarEnlaceDeInicio();

  await Supabase.initialize(
    url: ConfiguracionSupabase.urlDelProyecto,
    publishableKey: ConfiguracionSupabase.clavePublicable,
  );

  // Lee el tema guardado antes de mostrar la primera pantalla.
  await controladorTema.cargar();
  runApp(const AplicacionTechhelp());
}
