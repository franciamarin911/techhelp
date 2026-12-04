import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:techhelp/services/servicio_usuarios.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/validaciones.dart';
import 'package:techhelp/widgets/boton_principal.dart';

class PantallaNuevoTecnico extends StatefulWidget {
  const PantallaNuevoTecnico({super.key});

  @override
  State<PantallaNuevoTecnico> createState() => _EstadoPantallaNuevoTecnico();
}

class _EstadoPantallaNuevoTecnico extends State<PantallaNuevoTecnico> {
  final _claveDelFormulario = GlobalKey<FormState>();
  final _controladorDelNombre = TextEditingController();
  final _controladorDelCorreo = TextEditingController();
  final _controladorDeLaContrasena = TextEditingController();
  final _controladorDeLaConfirmacion = TextEditingController();

  bool _estaGuardando = false;
  bool _creacionExitosa = false;
  bool _ocultarContrasena = true;
  String? _mensajeDeError;

  @override
  void dispose() {
    _controladorDelNombre.dispose();
    _controladorDelCorreo.dispose();
    _controladorDeLaContrasena.dispose();
    _controladorDeLaConfirmacion.dispose();
    super.dispose();
  }

  Future<void> _crearTecnico() async {
    FocusScope.of(context).unfocus();

    final formularioEsValido = _claveDelFormulario.currentState!.validate();
    if (!formularioEsValido) return;

    setState(() {
      _estaGuardando = true;
      _mensajeDeError = null;
    });

    try {
      await ServicioUsuarios.crearTecnico(
        nombreCompleto: _controladorDelNombre.text,
        correo: _controladorDelCorreo.text,
        contrasenaInicial: _controladorDeLaContrasena.text,
      );

      if (!mounted) return;

      HapticFeedback.mediumImpact();
      setState(() {
        _estaGuardando = false;
        _creacionExitosa = true;
      });

      await Future.delayed(const Duration(milliseconds: 700));

      if (!mounted) return;

      // "true" le avisa a la pantalla anterior que se creó una cuenta.
      Navigator.of(context).pop(true);
    } on ErrorUsuarios catch (error) {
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
    final estaOcupado = _estaGuardando || _creacionExitosa;

    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo técnico')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _claveDelFormulario,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'La cuenta queda lista para usar. Entrega la contraseña '
                  'inicial a la persona en forma segura.',
                  style: TextStyle(
                    color: context.coloresTechhelp.textoSecundario,
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _controladorDelNombre,
                  enabled: !estaOcupado,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nombre completo',
                    hintText: 'Ej. Carlos Mamani',
                  ),
                  validator: Validaciones.validarNombreCompleto,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _controladorDelCorreo,
                  enabled: !estaOcupado,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: const InputDecoration(
                    labelText: 'Correo',
                    hintText: 'tecnico@ejemplo.com',
                  ),
                  validator: Validaciones.validarCorreo,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _controladorDeLaContrasena,
                  enabled: !estaOcupado,
                  obscureText: _ocultarContrasena,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: 'Contraseña inicial',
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
                  enabled: !estaOcupado,
                  obscureText: _ocultarContrasena,
                  textInputAction: TextInputAction.done,
                  autocorrect: false,
                  enableSuggestions: false,
                  onFieldSubmitted: (_) => _crearTecnico(),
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
                  texto: 'Crear cuenta de técnico',
                  estaCargando: _estaGuardando,
                  mostrarExito: _creacionExitosa,
                  alPresionar: _crearTecnico,
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed:
                      estaOcupado ? null : () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}