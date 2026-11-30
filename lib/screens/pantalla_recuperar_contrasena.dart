import 'package:material_ui/material_ui.dart';
import 'package:techhelp/services/servicio_autenticacion.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/validaciones.dart';
import 'package:techhelp/widgets/boton_principal.dart';
import 'package:techhelp/widgets/boton_tema.dart';

class PantallaRecuperarContrasena extends StatefulWidget {
  const PantallaRecuperarContrasena({super.key});

  @override
  State<PantallaRecuperarContrasena> createState() =>
      _EstadoPantallaRecuperarContrasena();
}

class _EstadoPantallaRecuperarContrasena
    extends State<PantallaRecuperarContrasena> {
  final _claveDelFormulario = GlobalKey<FormState>();
  final _controladorDelCorreo = TextEditingController();

  bool _estaEnviando = false;
  bool _correoEnviado = false;
  String? _mensajeDeError;

  @override
  void dispose() {
    _controladorDelCorreo.dispose();
    super.dispose();
  }

  Future<void> _enviarCorreo() async {
    FocusScope.of(context).unfocus();

    final formularioEsValido = _claveDelFormulario.currentState!.validate();
    if (!formularioEsValido) return;

    setState(() {
      _estaEnviando = true;
      _mensajeDeError = null;
    });

    try {
      await ServicioAutenticacion.enviarCorreoDeRecuperacion(
        _controladorDelCorreo.text,
      );

      if (!mounted) return;
      setState(() {
        _estaEnviando = false;
        _correoEnviado = true;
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
        title: const Text('Recuperar contraseña'),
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

    return SingleChildScrollView(
      key: const ValueKey('formulario'),
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _claveDelFormulario,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Escribe tu correo y te enviaremos un enlace para crear una '
              'contraseña nueva.',
              style: TextStyle(color: context.coloresTechhelp.textoSecundario),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _controladorDelCorreo,
              enabled: !_estaEnviando,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              onFieldSubmitted: (_) => _enviarCorreo(),
              decoration: const InputDecoration(labelText: 'Correo'),
              validator: Validaciones.validarCorreo,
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
              texto: 'Enviar enlace',
              estaCargando: _estaEnviando,
              alPresionar: _enviarCorreo,
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirMensajeDeRevision() {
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
            'Si ese correo tiene una cuenta, te enviamos un enlace para '
            'crear una contraseña nueva. Ábrelo desde este teléfono.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.coloresTechhelp.textoSecundario),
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