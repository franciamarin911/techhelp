import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/services/catalogo_categorias.dart';
import 'package:techhelp/services/servicio_tickets.dart';
import 'package:techhelp/utils/limitador_de_caracteres.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/textos_ticket.dart';
import 'package:techhelp/utils/validaciones.dart';
import 'package:techhelp/widgets/boton_principal.dart';
import 'package:techhelp/widgets/controles_seleccion.dart';

/// Edita los datos de una solicitud. Devuelve la solicitud actualizada.
class PantallaEditarTicket extends StatefulWidget {
  final Ticket ticket;

  const PantallaEditarTicket({super.key, required this.ticket});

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

  bool _estaGuardando = false;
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

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final colores = context.coloresTechhelp;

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
                  estaCargando: _estaGuardando,
                  alPresionar: _guardar,
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed:
                      _estaGuardando ? null : () => Navigator.of(context).pop(),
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