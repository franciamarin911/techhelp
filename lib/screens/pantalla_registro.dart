import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:techhelp/services/servicio_autenticacion.dart';
import 'package:techhelp/utils/constantes_app.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/utils/navegacion.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/validaciones.dart';
import 'package:techhelp/widgets/boton_principal.dart';
import 'package:techhelp/widgets/boton_tema.dart';
import 'package:techhelp/widgets/entrada_escalonada.dart';

class PantallaRegistro extends StatefulWidget {
  const PantallaRegistro({super.key});

  @override
  State<PantallaRegistro> createState() => _EstadoPantallaRegistro();
}

class _EstadoPantallaRegistro extends State<PantallaRegistro> {
  final _claveDelFormulario = GlobalKey<FormState>();
  final _controladorDelNombre = TextEditingController();
  final _controladorDelCorreo = TextEditingController();
  final _controladorDeLaContrasena = TextEditingController();
  final _controladorDeLaConfirmacion = TextEditingController();

  StreamSubscription<void>? _suscripcionDeSesion;

  bool _estaEnviando = false;
  bool _ocultarContrasena = true;
  bool _correoEnviado = false;
  bool _yaEntroALaApp = false;
  String _correoRegistrado = '';
  String? _mensajeDeError;

  @override
  void initState() {
    super.initState();
    // Si la persona abre el enlace de confirmación desde este teléfono,
    // la sesión se inicia sola y la llevamos a su pantalla.
    _suscripcionDeSesion = ServicioAutenticacion.cuandoSeIniciaSesion.listen(
      (_) => _entrarConLaCuentaConfirmada(),
    );
  }

  @override
  void dispose() {
    _suscripcionDeSesion?.cancel();
    _controladorDelNombre.dispose();
    _controladorDelCorreo.dispose();
    _controladorDeLaContrasena.dispose();
    _controladorDeLaConfirmacion.dispose();
    super.dispose();
  }

  Future<void> _entrarConLaCuentaConfirmada() async {
    if (!_correoEnviado || _yaEntroALaApp) return;
    _yaEntroALaApp = true;

    try {
      final perfil = await ServicioAutenticacion.obtenerPerfilDelUsuarioActual();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => pantallaSegunElRol(perfil)),
        (ruta) => false,
      );
    } on ErrorAutenticacion {
      // Si no se pudo leer el perfil, la persona puede iniciar sesión a mano.
      _yaEntroALaApp = false;
    }
  }

  Future<void> _crearCuenta() async {
    FocusScope.of(context).unfocus();

    final formularioEsValido = _claveDelFormulario.currentState!.validate();
    if (!formularioEsValido) return;

    setState(() {
      _estaEnviando = true;
      _mensajeDeError = null;
    });

    try {
      await ServicioAutenticacion.registrarEstudiante(
        nombreCompleto: _controladorDelNombre.text,
        correo: _controladorDelCorreo.text,
        contrasena: _controladorDeLaContrasena.text,
      );

      if (!mounted) return;

      setState(() {
        _estaEnviando = false;
        _correoEnviado = true;
        _correoRegistrado = _controladorDelCorreo.text.trim().toLowerCase();
      });
    } on ErrorAutenticacion catch (error) {
      if (!mounted) return;
      setState(() {
        _mensajeDeError = error.mensaje;
        _estaEnviando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crear cuenta'),
        actions: const [BotonTema()],
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: Movimiento.duracion(context, Movimiento.normal),
          child: _correoEnviado
              ? _construirMensajeDeRevision()
              : _construirFormulario(),
        ),
      ),
    );
  }

  Widget _construirFormulario() {
    final esquema = Theme.of(context).colorScheme;
    final colores = context.coloresTechhelp;

    return SingleChildScrollView(
      key: const ValueKey('formulario'),
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _claveDelFormulario,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EntradaEscalonada(
              posicion: 0,
              child: Text(
                'Solo para estudiantes con correo '
                '@${DominiosPermitidos.ejemplo}. Te enviaremos un enlace '
                'para confirmar tu cuenta.',
                style: TextStyle(color: colores.textoSecundario),
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _controladorDelNombre,
              enabled: !_estaEnviando,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nombre completo',
                hintText: 'Ej. Juan Pérez',
              ),
              validator: Validaciones.validarNombreCompleto,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _controladorDelCorreo,
              enabled: !_estaEnviando,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'Correo institucional',
                hintText: 'juan.perez@${DominiosPermitidos.ejemplo}',
              ),
              validator: Validaciones.validarCorreoInstitucional,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _controladorDeLaContrasena,
              enabled: !_estaEnviando,
              obscureText: _ocultarContrasena,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'Contraseña',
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
                    setState(() => _ocultarContrasena = !_ocultarContrasena);
                  },
                ),
              ),
              validator: Validaciones.validarContrasenaNueva,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _controladorDeLaConfirmacion,
              enabled: !_estaEnviando,
              obscureText: _ocultarContrasena,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              onFieldSubmitted: (_) => _crearCuenta(),
              decoration: const InputDecoration(
                labelText: 'Repite la contraseña',
              ),
              validator: (valor) => Validaciones.validarConfirmacionDeContrasena(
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
              texto: 'Crear cuenta',
              estaCargando: _estaEnviando,
              alPresionar: _crearCuenta,
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirMensajeDeRevision() {
    final colores = context.coloresTechhelp;
    final esquema = Theme.of(context).colorScheme;

    return Padding(
      key: const ValueKey('revision'),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.mark_email_read_outlined, size: 64, color: esquema.primary),
          const SizedBox(height: 16),
          const Text(
            'Revisa tu correo',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'Te enviamos un enlace a $_correoRegistrado. Ábrelo desde este '
            'teléfono para activar tu cuenta. Si no lo ves, revisa la '
            'carpeta de spam.',
            textAlign: TextAlign.center,
            style: TextStyle(color: colores.textoSecundario),
          ),
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Volver al inicio de sesión'),
          ),
        ],
      ),
    );
  }
}