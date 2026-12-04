import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/categoria.dart';
import 'package:techhelp/services/servicio_categorias.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/validaciones.dart';
import 'package:techhelp/widgets/boton_principal.dart';
import 'package:techhelp/widgets/dialogo_de_campo.dart';
import 'package:techhelp/widgets/entrada_escalonada.dart';
import 'package:techhelp/widgets/esqueletos.dart';
import 'package:techhelp/widgets/estados_de_pantalla.dart';

/// Administración de categorías. Solo se abre desde el panel del administrador.
class PantallaCategorias extends StatefulWidget {
  const PantallaCategorias({super.key});

  @override
  State<PantallaCategorias> createState() => _EstadoPantallaCategorias();
}

class _EstadoPantallaCategorias extends State<PantallaCategorias> {
  late Future<List<Categoria>> _futuroDeLasCategorias;
  bool _estaOcupado = false;

  @override
  void initState() {
    super.initState();
    _futuroDeLasCategorias = ServicioCategorias.listar();
  }

  void _recargarLaLista() {
    setState(() {
      _futuroDeLasCategorias = ServicioCategorias.listar();
    });
  }

  String? _validarNombre(String? valorEscrito) {
    final texto = (valorEscrito ?? '').trim();

    if (texto.isEmpty) return 'Escribe el nombre de la categoría.';

    final largo = Validaciones.contarCaracteres(texto);
    if (largo < 2 || largo > 40) return 'Debe tener de 2 a 40 caracteres.';

    return null;
  }

  Future<void> _ejecutarAccion(
    Future<void> Function() accion,
    String mensajeDeExito,
  ) async {
    setState(() => _estaOcupado = true);

    String mensajeParaLaPersona;
    try {
      await accion();
      mensajeParaLaPersona = mensajeDeExito;
    } on ErrorCategorias catch (error) {
      mensajeParaLaPersona = error.mensaje;
    }

    if (!mounted) return;

    setState(() => _estaOcupado = false);
    _recargarLaLista();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensajeParaLaPersona)),
    );
  }

  Future<void> _crearCategoria() async {
    final nombre = await showDialog<String>(
      context: context,
      builder: (_) => DialogoDeCampo(
        titulo: 'Nueva categoría',
        etiqueta: 'Nombre',
        textoInicial: '',
        textoDelBoton: 'Crear',
        validador: _validarNombre,
      ),
    );

    if (nombre == null || !mounted) return;

    await _ejecutarAccion(
      () => ServicioCategorias.crear(nombre),
      'Categoría creada.',
    );
  }

  Future<void> _renombrar(Categoria categoria) async {
    final nombreNuevo = await showDialog<String>(
      context: context,
      builder: (_) => DialogoDeCampo(
        titulo: 'Editar categoría',
        etiqueta: 'Nombre',
        textoInicial: categoria.nombre,
        textoDelBoton: 'Guardar',
        validador: _validarNombre,
      ),
    );

    if (nombreNuevo == null || !mounted) return;

    await _ejecutarAccion(
      () => ServicioCategorias.renombrar(
        clave: categoria.clave,
        nombreNuevo: nombreNuevo,
      ),
      'Categoría actualizada.',
    );
  }

  Future<void> _cambiarActiva(Categoria categoria, bool activa) {
    return _ejecutarAccion(
      () => ServicioCategorias.cambiarActiva(
        clave: categoria.clave,
        activa: activa,
      ),
      activa ? 'Categoría activada.' : 'Categoría desactivada.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Categorías'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _estaOcupado ? null : _recargarLaLista,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                'Las categorías desactivadas no se ofrecen en solicitudes '
                'nuevas, pero las solicitudes antiguas las conservan.',
                style: TextStyle(color: context.coloresTechhelp.textoSecundario),
              ),
            ),
            Expanded(child: _construirLista()),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: BotonPrincipal(
                texto: 'Nueva categoría',
                icono: Icons.add,
                alPresionar: _estaOcupado ? null : _crearCategoria,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirLista() {
    return FutureBuilder<List<Categoria>>(
      future: _futuroDeLasCategorias,
      builder: (contexto, instantanea) {
        if (instantanea.connectionState != ConnectionState.done) {
          return const EsqueletosDeTarjetas();
        }

        if (instantanea.hasError) {
          final error = instantanea.error;
          return EstadoDeError(
            mensaje: error is ErrorCategorias
                ? error.mensaje
                : 'Ocurrió un problema al cargar las categorías.',
            alReintentar: _recargarLaLista,
          );
        }

        final categorias = instantanea.data ?? [];

        if (categorias.isEmpty) {
          return const EstadoVacio(
            icono: Icons.category_outlined,
            titulo: 'Aún no hay categorías.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: categorias.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, posicion) => EntradaEscalonada(
            posicion: posicion,
            child: _construirTarjeta(categorias[posicion]),
          ),
        );
      },
    );
  }

  Widget _construirTarjeta(Categoria categoria) {
    final colores = context.coloresTechhelp;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _estaOcupado ? null : () => _renombrar(categoria),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      categoria.nombre,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      categoria.activa ? 'Activa' : 'Desactivada',
                      style: TextStyle(
                        fontSize: 13,
                        color: colores.textoSecundario,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: categoria.activa,
                onChanged: _estaOcupado
                    ? null
                    : (valor) => _cambiarActiva(categoria, valor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}