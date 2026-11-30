import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:techhelp/services/servicio_tickets.dart';
import 'package:techhelp/utils/constantes_app.dart';
import 'package:techhelp/utils/limitador_de_caracteres.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/textos_ticket.dart';
import 'package:techhelp/utils/validaciones.dart';
import 'package:techhelp/widgets/boton_principal.dart';
import 'package:techhelp/widgets/controles_seleccion.dart';

class PantallaNuevoTicket extends StatefulWidget {
  const PantallaNuevoTicket({super.key});

  @override
  State<PantallaNuevoTicket> createState() => _EstadoPantallaNuevoTicket();
}

class _EstadoPantallaNuevoTicket extends State<PantallaNuevoTicket> {
  final _claveDelFormulario = GlobalKey<FormState>();
  final _controladorDelTitulo = TextEditingController();
  final _controladorDeLaDescripcion = TextEditingController();
  final _controladorDeLaUbicacion = TextEditingController();

  String? _categoriaElegida;
  String _prioridadElegida = PrioridadesTicket.media;
  String? _errorDeCategoria;

  bool _estaGuardando = false;
  bool _envioExitoso = false;
  String? _mensajeDeError;

  @override
  void initState() {
    super.initState();
    _controladorDelTitulo.addListener(_actualizarContadores);
    _controladorDeLaDescripcion.addListener(_actualizarContadores);
    _controladorDeLaUbicacion.addListener(_actualizarContadores);
  }

  void _actualizarContadores() {
    setState(() {});
  }

  @override
  void dispose() {
    _controladorDelTitulo.dispose();
    _controladorDeLaDescripcion.dispose();
    _controladorDeLaUbicacion.dispose();
    super.dispose();
  }

  Future<void> _enviarSolicitud() async {
    FocusScope.of(context).unfocus();

    final formularioEsValido = _claveDelFormulario.currentState!.validate();
    final faltaLaCategoria = _categoriaElegida == null;

    setState(() {
      _errorDeCategoria = faltaLaCategoria ? 'Selecciona una categoría.' : null;
    });

    if (!formularioEsValido || faltaLaCategoria) return;

    setState(() {
      _estaGuardando = true;
      _mensajeDeError = null;
    });

    try {
      await ServicioTickets.crearTicket(
        titulo: _controladorDelTitulo.text,
        descripcion: _controladorDeLaDescripcion.text,
        categoria: _categoriaElegida!,
        prioridad: _prioridadElegida,
        ubicacion: _controladorDeLaUbicacion.text,
      );

      if (!mounted) return;

      HapticFeedback.mediumImpact();
      setState(() {
        _estaGuardando = false;
        _envioExitoso = true;
      });

      // Deja ver la palomita un instante antes de volver a la lista.
      await Future.delayed(const Duration(milliseconds: 700));

      if (!mounted) return;

      // "true" le avisa a la pantalla anterior que se creó una solicitud.
      Navigator.of(context).pop(true);
    } on ErrorTickets catch (error) {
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
    final colores = context.coloresTechhelp;
    final estaOcupado = _estaGuardando || _envioExitoso;

    return Scaffold(
      appBar: AppBar(title: const Text('Nueva solicitud')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _claveDelFormulario,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _controladorDelTitulo,
                  enabled: !estaOcupado,
                  inputFormatters: const [LimitadorDeCaracteres(80)],
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Título',
                    hintText: 'Ej. Proyector no enciende',
                    counterText:
                        '${Validaciones.contarCaracteres(_controladorDelTitulo.text)}/80',
                  ),
                  validator: Validaciones.validarTitulo,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _controladorDeLaDescripcion,
                  enabled: !estaOcupado,
                  inputFormatters: const [LimitadorDeCaracteres(500)],
                  minLines: 3,
                  maxLines: 5,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Descripción',
                    hintText: 'Cuéntanos qué ocurre',
                    alignLabelWithHint: true,
                    counterText:
                        '${Validaciones.contarCaracteres(_controladorDeLaDescripcion.text)}/500',
                  ),
                  validator: Validaciones.validarDescripcion,
                ),
                const SizedBox(height: 12),
                Text(
                  'Categoría',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colores.textoSecundario,
                  ),
                ),
                const SizedBox(height: 8),
                ChipsDeOpciones<String>(
                  opciones: CategoriasTicket.nombresVisibles,
                  valorElegido: _categoriaElegida,
                  alElegir: estaOcupado
                      ? null
                      : (valor) => setState(() {
                            _categoriaElegida = valor;
                            _errorDeCategoria = null;
                          }),
                ),
                AnimatedSize(
                  duration: Movimiento.duracion(context, Movimiento.normal),
                  alignment: Alignment.topLeft,
                  child: _errorDeCategoria == null
                      ? const SizedBox(width: double.infinity)
                      : Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _errorDeCategoria!,
                            style: TextStyle(
                              fontSize: 12,
                              color: esquema.error,
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Prioridad',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colores.textoSecundario,
                  ),
                ),
                const SizedBox(height: 8),
                SelectorSegmentado<String>(
                  opciones: TextosTicket.prioridadesVisibles,
                  valorElegido: _prioridadElegida,
                  alElegir: estaOcupado
                      ? null
                      : (valor) => setState(() => _prioridadElegida = valor),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _controladorDeLaUbicacion,
                  enabled: !estaOcupado,
                  inputFormatters: const [LimitadorDeCaracteres(80)],
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Ubicación',
                    hintText: 'Ej. Aula 204, Laboratorio 3, Biblioteca',
                    counterText:
                        '${Validaciones.contarCaracteres(_controladorDeLaUbicacion.text)}/80',
                  ),
                  validator: Validaciones.validarUbicacion,
                ),
                AnimatedSize(
                  duration: Movimiento.duracion(context, Movimiento.normal),
                  alignment: Alignment.topLeft,
                  child: _mensajeDeError == null
                      ? const SizedBox(width: double.infinity, height: 8)
                      : Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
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
                  texto: 'Enviar solicitud',
                  estaCargando: _estaGuardando,
                  mostrarExito: _envioExitoso,
                  alPresionar: _enviarSolicitud,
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