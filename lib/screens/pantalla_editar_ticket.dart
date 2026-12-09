import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/foto_ticket.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/services/cache_portadas.dart';
import 'package:techhelp/services/catalogo_categorias.dart';
import 'package:techhelp/services/servicio_fotos.dart';
import 'package:techhelp/services/servicio_tickets.dart';
import 'package:techhelp/utils/limitador_de_caracteres.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/textos_ticket.dart';
import 'package:techhelp/utils/validaciones.dart';
import 'package:techhelp/widgets/boton_principal.dart';
import 'package:techhelp/widgets/controles_seleccion.dart';
import 'package:techhelp/widgets/esqueletos.dart';
import 'package:techhelp/widgets/galeria_de_fotos.dart';
import 'package:techhelp/widgets/selector_de_fotos.dart';

/// Edita los datos y las fotos de una solicitud.
/// Devuelve la solicitud actualizada (las fotos se guardan al instante).
class PantallaEditarTicket extends StatefulWidget {
  final Ticket ticket;
  final bool puedeAgregarFotos;
  final bool puedeQuitarFotos;

  const PantallaEditarTicket({
    super.key,
    required this.ticket,
    this.puedeAgregarFotos = false,
    this.puedeQuitarFotos = false,
  });

  @override
  State<PantallaEditarTicket> createState() => _EstadoPantallaEditarTicket();
}

class _EstadoPantallaEditarTicket extends State<PantallaEditarTicket> {
  final _claveDelFormulario = GlobalKey<FormState>();
  late final TextEditingController _controladorDelTitulo =
      TextEditingController(text: widget.ticket.titulo);
  late final TextEditingController _controladorDeLaDescripcion =
      TextEditingController(text: widget.ticket.descripcion);
  late final TextEditingController _controladorDeLaUbicacion =
      TextEditingController(text: widget.ticket.ubicacion);

  late String _categoriaElegida = widget.ticket.categoria;
  late String _prioridadElegida = widget.ticket.prioridad;

  List<FotoTicket> _fotos = [];
  bool _estanCargandoLasFotos = true;
  bool _fallaronLasFotos = false;
  bool _estaProcesandoFoto = false;

  bool _estaGuardando = false;
  String? _mensajeDeError;

  @override
  void initState() {
    super.initState();
    _controladorDelTitulo.addListener(_actualizarContadores);
    _controladorDeLaDescripcion.addListener(_actualizarContadores);
    _controladorDeLaUbicacion.addListener(_actualizarContadores);
    _cargarFotos();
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

  Future<void> _cargarFotos() async {
    try {
      final fotos = await ServicioFotos.listarFotosDelTicket(widget.ticket.id);
      if (!mounted) return;
      setState(() {
        _fotos = fotos;
        _estanCargandoLasFotos = false;
      });
    } on ErrorFotos {
      if (!mounted) return;
      setState(() {
        _estanCargandoLasFotos = false;
        _fallaronLasFotos = true;
      });
    }
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  Future<void> _agregarFoto() async {
    final origen = await pedirOrigenDeFoto(context);
    if (origen == null || !mounted) return;

    try {
      final imagen = await ServicioFotos.elegirImagen(origen);
      if (imagen == null || !mounted) return;

      setState(() => _estaProcesandoFoto = true);

      await ServicioFotos.subirFoto(
        idDelTicket: widget.ticket.id,
        imagen: imagen,
      );

      final fotos = await ServicioFotos.listarFotosDelTicket(widget.ticket.id);
      CachePortadas.invalidar();

      if (!mounted) return;

      setState(() {
        _fotos = fotos;
        _estaProcesandoFoto = false;
      });
      _mostrarMensaje('Foto agregada.');
    } on ErrorFotos catch (error) {
      if (!mounted) return;
      setState(() => _estaProcesandoFoto = false);
      _mostrarMensaje(error.mensaje);
    }
  }

  Future<void> _quitarFoto(FotoTicket foto) async {
    final confirmo = await showDialog<bool>(
      context: context,
      builder: (contextoDelDialogo) => AlertDialog(
        title: const Text('¿Quitar esta foto?'),
        content: const Text('La foto se borrará de la solicitud.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contextoDelDialogo).pop(false),
            child: const Text('Volver'),
          ),
          TextButton(
            onPressed: () => Navigator.of(contextoDelDialogo).pop(true),
            child: Text(
              'Sí, quitar',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Theme.of(contextoDelDialogo).colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmo != true || !mounted) return;

    setState(() => _estaProcesandoFoto = true);

    try {
      await ServicioFotos.eliminarFoto(foto.id);
      final fotos = await ServicioFotos.listarFotosDelTicket(widget.ticket.id);
      CachePortadas.invalidar();

      if (!mounted) return;

      setState(() {
        _fotos = fotos;
        _estaProcesandoFoto = false;
      });
      _mostrarMensaje('Foto quitada.');
    } on ErrorFotos catch (error) {
      if (!mounted) return;
      setState(() => _estaProcesandoFoto = false);
      _mostrarMensaje(error.mensaje);
    }
  }

  /// Categorías disponibles, más la actual aunque ya esté desactivada.
  Map<String, String> _categoriasParaElegir() {
    final categorias = Map<String, String>.of(CatalogoCategorias.activas);
    categorias.putIfAbsent(
      widget.ticket.categoria,
      () => CatalogoCategorias.nombreDe(widget.ticket.categoria),
    );
    return categorias;
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();

    if (!_claveDelFormulario.currentState!.validate()) return;

    setState(() {
      _estaGuardando = true;
      _mensajeDeError = null;
    });

    try {
      final ticketActualizado = await ServicioTickets.editarTicket(
        idDelTicket: widget.ticket.id,
        titulo: _controladorDelTitulo.text,
        descripcion: _controladorDeLaDescripcion.text,
        categoria: _categoriaElegida,
        prioridad: _prioridadElegida,
        ubicacion: _controladorDeLaUbicacion.text,
      );

      if (!mounted) return;
      Navigator.of(context).pop(ticketActualizado);
    } on ErrorTickets catch (error) {
      if (!mounted) return;
      setState(() {
        _mensajeDeError = error.mensaje;
        _estaGuardando = false;
      });
    }
  }

  Widget _construirSeccionDeFotos() {
    final colores = context.coloresTechhelp;

    final hayAlgoQueMostrar = widget.puedeAgregarFotos ||
        widget.puedeQuitarFotos ||
        _fotos.isNotEmpty;
    if (!hayAlgoQueMostrar) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Text(
          'FOTOS (${_fotos.length}/${ServicioFotos.maximoDeFotos})',
          style: EstiloHud.etiqueta(colores.textoSecundario),
        ),
        const SizedBox(height: 10),
        if (_estanCargandoLasFotos)
          const CajaEsqueleto(alto: 90, radio: 16)
        else if (_fallaronLasFotos)
          Text(
            'No se pudieron cargar las fotos.',
            style: TextStyle(color: colores.textoSecundario),
          )
        else
          GaleriaDeFotos(
            fotos: _fotos,
            maximo: ServicioFotos.maximoDeFotos,
            puedeAgregar: widget.puedeAgregarFotos,
            puedeQuitar: widget.puedeQuitarFotos,
            estaOcupada: _estaProcesandoFoto,
            alAgregar: _agregarFoto,
            alQuitar: _quitarFoto,
          ),
        const SizedBox(height: 8),
        Text(
          'Los cambios en las fotos se guardan al instante.',
          style: TextStyle(fontSize: 12, color: colores.textoSecundario),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final colores = context.coloresTechhelp;
    final ocupado = _estaGuardando || _estaProcesandoFoto;

    return Scaffold(
      appBar: AppBar(title: const Text('Editar solicitud')),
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
                  enabled: !_estaGuardando,
                  inputFormatters: const [LimitadorDeCaracteres(80)],
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Título',
                    counterText:
                        '${Validaciones.contarCaracteres(_controladorDelTitulo.text)}/80',
                  ),
                  validator: Validaciones.validarTitulo,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _controladorDeLaDescripcion,
                  enabled: !_estaGuardando,
                  inputFormatters: const [LimitadorDeCaracteres(500)],
                  minLines: 3,
                  maxLines: 5,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Descripción',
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
                  opciones: _categoriasParaElegir(),
                  valorElegido: _categoriaElegida,
                  alElegir: _estaGuardando
                      ? null
                      : (valor) => setState(() => _categoriaElegida = valor),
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
                  alElegir: _estaGuardando
                      ? null
                      : (valor) => setState(() => _prioridadElegida = valor),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _controladorDeLaUbicacion,
                  enabled: !_estaGuardando,
                  inputFormatters: const [LimitadorDeCaracteres(80)],
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Ubicación',
                    counterText:
                        '${Validaciones.contarCaracteres(_controladorDeLaUbicacion.text)}/80',
                  ),
                  validator: Validaciones.validarUbicacion,
                ),
                _construirSeccionDeFotos(),
                AnimatedSize(
                  duration: Movimiento.duracion(context, Movimiento.normal),
                  alignment: Alignment.topLeft,
                  child: _mensajeDeError == null
                      ? const SizedBox(width: double.infinity, height: 16)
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
                  texto: 'Guardar cambios',
                  icono: Icons.save_outlined,
                  estaCargando: _estaGuardando,
                  alPresionar: _estaProcesandoFoto ? null : _guardar,
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: ocupado ? null : () => Navigator.of(context).pop(),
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