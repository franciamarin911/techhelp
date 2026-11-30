import 'package:material_ui/material_ui.dart';
import 'package:techhelp/services/servicio_autenticacion.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/utils/navegacion.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/validaciones.dart';
import 'package:techhelp/widgets/boton_principal.dart';

/// Se abre sola cuando la persona toca el enlace de recuperación del correo.
class PantallaNuevaContrasena extends StatefulWidget {
  /// Evita abrir esta pantalla dos veces si el aviso llega repetido.
  static bool estaAbierta = false;

  const PantallaNuevaContrasena({super.key});

  @override
  State<PantallaNuevaContrasena> createState() =>
      _EstadoPantallaNuevaContrasena();
}

class _EstadoPantallaNuevaContrasena extends State<PantallaNuevaContrasena> {
  final _claveDelFormulario = GlobalKey<FormState>();
  final _controladorDeLaContrasena = TextEditingController();
  final _controladorDeLaConfirmacion = TextEditingController();

  bool _estaGuardando = false;
  bool _ocultarContrasena = true;
  String? _mensajeDeError;

  @override
  void initState() {
    super.initState();
    PantallaNuevaContrasena.estaAbierta = true;
  }

  @override
  void dispose() {
    PantallaNuevaContrasena.estaAbierta = false;
    _controladorDeLaContrasena.dispose();
    _controladorDeLaConfirmacion.dispose();
    super.dispose();
  }

  Future<void> _guardarContrasena() async {
    FocusScope.of(context).unfocus();

    final formularioEsValido = _claveDelFormulario.currentState!.validate();
    if (!formularioEsValido) return;

    setState(() {
      _estaGuardando = true;
      _mensajeDeError = null;
    });

    try {
      await ServicioAutenticacion.actualizarContrasena(
        _controladorDeLaContrasena.text,
      );
      final perfil = await ServicioAutenticacion.obtenerPerfilDelUsuarioActual();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Contraseña actualizada.')),
      );

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => pantallaSegunElRol(perfil)),
        (ruta) => false,
      );
    } on ErrorAutenticacion catch (error) {
      if (!mounted) return;
      setState(() {
        _mensajeDeError = error.mensaje;
        _estaGuardando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Nueva contraseña'),
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _claveDelFormulario,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Crea una contraseña nueva para tu cuenta.',
                    style: TextStyle(
                      color: context.coloresTechhelp.textoSecundario,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _controladorDeLaContrasena,
                    enabled: !_estaGuardando,
                    obscureText: _ocultarContrasena,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: 'Contraseña nueva',
                      helperText: 'Mínimo 8 caracteres, con letras y números.',
                      suffixIcon: IconButton(
                        tooltip: _ocultarContrasena
                            ? 'Mostrar contraseña'
                            : 'Ocultar contraseña',
                        icon: Icon(
                          _ocultarContrasena
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () {
                          setState(
                            () => _ocultarContrasena = !_ocultarContrasena,
                          );
                        },
                      ),
                    ),
                    validator: Validaciones.validarContrasenaNueva,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _controladorDeLaConfirmacion,
                    enabled: !_estaGuardando,
                    obscureText: _ocultarContrasena,
                    textInputAction: TextInputAction.done,
                    autocorrect: false,
                    enableSuggestions: false,
                    onFieldSubmitted: (_) => _guardarContrasena(),
                    decoration: const InputDecoration(
                      labelText: 'Repite la contraseña',
                    ),
                    validator: (valor) =>
                        Validaciones.validarConfirmacionDeContrasena(
                      valor,
                      _controladorDeLaContrasena.text,
                    ),
                  ),
                  AnimatedSize(
                    duration: Movimiento.duracion(context, Movimiento.normal),
                    alignment: Alignment.topLeft,
                    child: _mensajeDeError == null
                        ? const SizedBox(width: double.infinity, height: 16)
                        : Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Text(
                              _mensajeDeError!,
                              style: TextStyle(
                                color: esquema.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                  ),
                  BotonPrincipal(
                    texto: 'Guardar contraseña',
                    estaCargando: _estaGuardando,
                    alPresionar: _guardarContrasena,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _estaGuardando
                        ? null
                        : () => cerrarSesionYVolverAlLogin(context),
                    child: const Text('Cancelar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}