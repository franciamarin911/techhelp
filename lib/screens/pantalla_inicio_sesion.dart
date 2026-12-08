import 'package:material_ui/material_ui.dart';
import 'package:techhelp/screens/pantalla_recuperar_contrasena.dart';
import 'package:techhelp/screens/pantalla_registro.dart';
import 'package:techhelp/services/servicio_autenticacion.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/utils/navegacion.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/validaciones.dart';
import 'package:techhelp/widgets/boton_principal.dart';
import 'package:techhelp/widgets/boton_tema.dart';
import 'package:techhelp/widgets/entrada_escalonada.dart';
import 'package:techhelp/utils/plataforma.dart';

class PantallaInicioSesion extends StatefulWidget {
  const PantallaInicioSesion({super.key});

  @override
  State<PantallaInicioSesion> createState() => _EstadoPantallaInicioSesion();
}

class _EstadoPantallaInicioSesion extends State<PantallaInicioSesion> {
  final _claveDelFormulario = GlobalKey<FormState>();
  final _controladorDelCorreo = TextEditingController();
  final _controladorDeLaContrasena = TextEditingController();

  bool _estaIniciandoSesion = false;
  bool _ocultarContrasena = true;
  String? _mensajeDeError;

  @override
  void dispose() {
    _controladorDelCorreo.dispose();
    _controladorDeLaContrasena.dispose();
    super.dispose();
  }

  Future<void> _iniciarSesion() async {
    FocusScope.of(context).unfocus();

    final formularioEsValido = _claveDelFormulario.currentState!.validate();
    if (!formularioEsValido) return;

    setState(() {
      _estaIniciandoSesion = true;
      _mensajeDeError = null;
    });

    try {
      final perfil = await ServicioAutenticacion.iniciarSesion(
        correo: _controladorDelCorreo.text,
        contrasena: _controladorDeLaContrasena.text,
      );

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => pantallaSegunElRol(perfil)),
        (ruta) => false,
      );
    } on ErrorAutenticacion catch (error) {
      if (!mounted) return;
      setState(() {
        _mensajeDeError = error.mensaje;
        _estaIniciandoSesion = false;
      });
    }
  }

  void _abrirPantalla(Widget pantalla) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => pantalla));
  }

  void _recuperarContrasena() {
    if (Plataforma.esWindows) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Para recuperar tu contraseña usa la versión web o la del celular.',
          ),
        ),
      );
      return;
    }
    _abrirPantalla(const PantallaRecuperarContrasena());
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Form(
            key: _claveDelFormulario,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerRight,
                  child: BotonTema(),
                ),
                const SizedBox(height: 24),
                EntradaEscalonada(
                  posicion: 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: esquema.primary,
                            width: 1.5,
                          ),
                          color: esquema.primary.withValues(alpha: 0.12),
                          boxShadow: [
                            BoxShadow(
                              color: esquema.primary.withValues(alpha: 0.35),
                              blurRadius: 22,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.hub_outlined,
                          size: 28,
                          color: esquema.primary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'TECHHELP',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'CENTRO DE SOPORTE TÉCNICO',
                        style: EstiloHud.etiqueta(
                          context.coloresTechhelp.textoSecundario,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                EntradaEscalonada(
                  posicion: 1,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _controladorDelCorreo,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        enableSuggestions: false,
                        enabled: !_estaIniciandoSesion,
                        decoration: const InputDecoration(
                          labelText: 'Correo',
                          hintText: 'nombre@ejemplo.com',
                        ),
                        validator: Validaciones.validarCorreo,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _controladorDeLaContrasena,
                        obscureText: _ocultarContrasena,
                        textInputAction: TextInputAction.done,
                        autocorrect: false,
                        enableSuggestions: false,
                        enabled: !_estaIniciandoSesion,
                        onFieldSubmitted: (_) => _iniciarSesion(),
                        decoration: InputDecoration(
                          labelText: 'Contraseña',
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
                              setState(() {
                                _ocultarContrasena = !_ocultarContrasena;
                              });
                            },
                          ),
                        ),
                        validator: Validaciones.validarContrasena,
                      ),
                    ],
                  ),
                ),
                AnimatedSize(
                  duration: Movimiento.duracion(context, Movimiento.normal),
                  alignment: Alignment.topCenter,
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
                EntradaEscalonada(
                  posicion: 2,
                  child: BotonPrincipal(
                    texto: 'Iniciar sesión',
                    estaCargando: _estaIniciandoSesion,
                    alPresionar: _iniciarSesion,
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _estaIniciandoSesion ? null : _recuperarContrasena,
                  child: const Text('¿Olvidaste tu contraseña?'),
                ),
                const SizedBox(height: 4),
                OutlinedButton(
                  onPressed: _estaIniciandoSesion
                      ? null
                      : () => _abrirPantalla(const PantallaRegistro()),
                  child: const Text('Crear cuenta de estudiante'),
                ),
                const SizedBox(height: 32),
                Text(
                  'Prototipo académico independiente. No es una plataforma '
                  'oficial. Datos ficticios.',
                  style: TextStyle(
                    fontSize: 12,
                    color: context.coloresTechhelp.textoSecundario,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
