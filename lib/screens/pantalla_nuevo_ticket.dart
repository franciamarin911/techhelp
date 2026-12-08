import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/foto_ticket.dart';
import 'package:techhelp/services/servicio_fotos.dart';
import 'package:techhelp/services/servicio_tickets.dart';
import 'package:techhelp/utils/constantes_app.dart';
import 'package:techhelp/utils/limitador_de_caracteres.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/textos_ticket.dart';
import 'package:techhelp/utils/validaciones.dart';
import 'package:techhelp/widgets/boton_principal.dart';
import 'package:techhelp/widgets/controles_seleccion.dart';
import 'package:techhelp/widgets/selector_de_fotos.dart';
import 'package:techhelp/services/catalogo_categorias.dart';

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

  final List<ImagenElegida> _fotos = [];

  String? _categoriaElegida;
  String _prioridadElegida = PrioridadesTicket.media;
  String? _errorDeCategoria;

  bool _estaGuardando = false;
  bool _envioExitoso = false;
  String? _mensajeDeError;
  String? _mensajeDeProgreso;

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

  Future<void> _elegirFoto() async {
    final origen = await pedirOrigenDeFoto(context);
    if (origen == null || !mounted) return;

    try {
      final imagen = await ServicioFotos.elegirImagen(origen);
      if (imagen == null || !mounted) return;

      setState(() => _fotos.add(imagen));
    } on ErrorFotos catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.mensaje)));
    }
  }

  void _quitarFoto(int posicion) {
    setState(() => _fotos.removeAt(posicion));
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
      _mensajeDeProgreso = null;
    });

    try {
      final idDeLaSolicitud = await ServicioTickets.crearTicket(
        titulo: _controladorDelTitulo.text,
        descripcion: _controladorDeLaDescripcion.text,
        categoria: _categoriaElegida!,
        prioridad: _prioridadElegida,
        ubicacion: _controladorDeLaUbicacion.text,
      );

      // La solicitud ya existe. Ahora se suben las fotos, una por una.
      // Si alguna falla, la solicitud igual queda creada.
      var fotosQueFallaron = 0;
      ServicioFotos.ultimoError = null;
      for (var posicion = 0; posicion < _fotos.length; posicion++) {
        if (!mounted) return;
        setState(() {
          _mensajeDeProgreso =
              'Subiendo foto ${posicion + 1} de ${_fotos.length}...';
        });

        try {
          await ServicioFotos.subirFoto(
            idDelTicket: idDeLaSolicitud,
            imagen: _fotos[posicion],
          );
        } on ErrorFotos catch (error) {
          fotosQueFallaron++;
          ServicioFotos.ultimoError = error.mensaje;
        }
      }

      if (!mounted) return;

      HapticFeedback.mediumImpact();
      setState(() {
        _estaGuardando = false;
        _envioExitoso = true;
        _mensajeDeProgreso = null;
      });

      // Deja ver la palomita un instante antes de volver a la lista.
      await Future.delayed(const Duration(milliseconds: 700));

      if (!mounted) return;

      // Devuelve cuántas fotos no se pudieron subir (0 = todo bien).
      Navigator.of(context).pop(fotosQueFallaron);
    } on ErrorTickets catch (error) {
      if (!mounted) return;
      setState(() {
        _mensajeDeError = error.mensaje;
        _estaGuardando = false;
        _mensajeDeProgreso = null;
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
                  opciones: CatalogoCategorias.activas,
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
                const SizedBox(height: 8),
                Text(
                  'Fotos (opcional, máximo ${ServicioFotos.maximoDeFotos})',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colores.textoSecundario,
                  ),
                ),
                const SizedBox(height: 8),
                SelectorDeFotos(
                  fotos: _fotos,
                  maximo: ServicioFotos.maximoDeFotos,
                  habilitado: !estaOcupado,
                  alAgregar: _elegirFoto,
                  alQuitar: _quitarFoto,
                ),
                AnimatedSize(
                  duration: Movimiento.duracion(context, Movimiento.normal),
                  alignment: Alignment.topLeft,
                  child: _mensajeDeError == null && _mensajeDeProgreso == null
                      ? const SizedBox(width: double.infinity, height: 16)
                      : Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            _mensajeDeError ?? _mensajeDeProgreso!,
                            style: TextStyle(
                              color: _mensajeDeError != null
                                  ? esquema.error
                                  : colores.textoSecundario,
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
                  onPressed: estaOcupado
                      ? null
                      : () => Navigator.of(context).pop(),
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
