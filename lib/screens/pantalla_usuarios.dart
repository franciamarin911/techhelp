import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/perfil_usuario.dart';
import 'package:techhelp/screens/pantalla_nuevo_tecnico.dart';
import 'package:techhelp/services/servicio_usuarios.dart';
import 'package:techhelp/utils/constantes_app.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/validaciones.dart';
import 'package:techhelp/widgets/boton_principal.dart';
import 'package:techhelp/widgets/controles_seleccion.dart';
import 'package:techhelp/widgets/entrada_escalonada.dart';
import 'package:techhelp/widgets/esqueletos.dart';
import 'package:techhelp/widgets/estados_de_pantalla.dart';
import 'package:techhelp/widgets/presionable.dart';
import 'package:techhelp/widgets/paginador.dart';

/// Lista y gestión de usuarios. Solo se abre desde el panel del administrador.
class PantallaUsuarios extends StatefulWidget {
  final PerfilUsuario perfilDelAdministrador;

  const PantallaUsuarios({super.key, required this.perfilDelAdministrador});

  @override
  State<PantallaUsuarios> createState() => _EstadoPantallaUsuarios();
}

class _EstadoPantallaUsuarios extends State<PantallaUsuarios> {
  static const String _filtroTodos = 'todos';

  static const Map<String, String> _opcionesDeFiltro = {
    _filtroTodos: 'Todos',
    Roles.tecnico: 'Técnicos',
    Roles.solicitante: 'Estudiantes',
  };

  static const Map<String, String> _nombresDeRol = {
    Roles.solicitante: 'Estudiante',
    Roles.tecnico: 'Técnico',
    Roles.administrador: 'Administrador',
  };

  late Future<List<PerfilUsuario>> _futuroDeLosUsuarios;
  static const int _usuariosPorPagina = 10;

  String _filtroElegido = _filtroTodos;
  String _busqueda = '';
  int _pagina = 0;
  bool _estaOcupado = false;

  @override
  void initState() {
    super.initState();
    _futuroDeLosUsuarios = ServicioUsuarios.listarUsuarios();
  }

  void _recargarLaLista() {
    setState(() {
      _futuroDeLosUsuarios = ServicioUsuarios.listarUsuarios();
    });
  }

  Future<void> _actualizarDeslizando() async {
    _recargarLaLista();
    try {
      await _futuroDeLosUsuarios;
    } catch (_) {
      // El error ya se muestra en pantalla; aquí solo se termina el giro.
    }
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  List<PerfilUsuario> _aplicarFiltro(List<PerfilUsuario> todos) {
    final texto = _busqueda.trim().toLowerCase();

    return todos.where((usuario) {
      final coincideElRol =
          _filtroElegido == _filtroTodos || usuario.rol == _filtroElegido;
      final coincideElTexto =
          texto.isEmpty ||
          usuario.nombreCompleto.toLowerCase().contains(texto) ||
          usuario.correo.toLowerCase().contains(texto);
      return coincideElRol && coincideElTexto;
    }).toList();
  }

  Future<void> _abrirFormularioDeNuevoTecnico() async {
    final seCreoUnaCuenta = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const PantallaNuevoTecnico()),
    );

    if (seCreoUnaCuenta != true || !mounted) return;

    _recargarLaLista();
    _mostrarMensaje('Cuenta de técnico creada.');
  }

  // ---------------------------------------------------------------
  // Acciones sobre un usuario
  // ---------------------------------------------------------------

  void _mostrarAcciones(PerfilUsuario usuario) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (contextoDeLaHoja) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                usuario.nombreCompleto,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Editar nombre'),
              onTap: () {
                Navigator.of(contextoDeLaHoja).pop();
                _editarNombre(usuario);
              },
            ),
            ListTile(
              leading: const Icon(Icons.lock_reset),
              title: const Text('Restablecer contraseña'),
              onTap: () {
                Navigator.of(contextoDeLaHoja).pop();
                _restablecerContrasena(usuario);
              },
            ),
            ListTile(
              leading: Icon(
                usuario.activo ? Icons.block : Icons.check_circle_outline,
              ),
              title: Text(
                usuario.activo ? 'Desactivar cuenta' : 'Reactivar cuenta',
              ),
              onTap: () {
                Navigator.of(contextoDeLaHoja).pop();
                _cambiarEstadoActivo(usuario);
              },
            ),
          ],
        ),
      ),
    );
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
    } on ErrorUsuarios catch (error) {
      mensajeParaLaPersona = error.mensaje;
    }

    if (!mounted) return;

    setState(() => _estaOcupado = false);
    _recargarLaLista();
    _mostrarMensaje(mensajeParaLaPersona);
  }

  Future<void> _editarNombre(PerfilUsuario usuario) async {
    final nombreNuevo = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoDeCampo(
        titulo: 'Editar nombre',
        etiqueta: 'Nombre completo',
        textoInicial: usuario.nombreCompleto,
        textoDelBoton: 'Guardar',
        validador: Validaciones.validarNombreCompleto,
      ),
    );

    if (nombreNuevo == null || !mounted) return;

    await _ejecutarAccion(
      () => ServicioUsuarios.cambiarNombre(
        idDelUsuario: usuario.id,
        nombreNuevo: nombreNuevo,
      ),
      'Nombre actualizado.',
    );
  }

  Future<void> _restablecerContrasena(PerfilUsuario usuario) async {
    final contrasenaNueva = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoDeCampo(
        titulo: 'Restablecer contraseña',
        etiqueta: 'Contraseña nueva',
        textoInicial: '',
        textoDelBoton: 'Cambiar',
        esContrasena: true,
        textoDeAyuda: 'Mínimo 8 caracteres, con letras y números.',
        validador: Validaciones.validarContrasenaNueva,
      ),
    );

    if (contrasenaNueva == null || !mounted) return;

    await _ejecutarAccion(
      () => ServicioUsuarios.restablecerContrasena(
        idDelUsuario: usuario.id,
        contrasenaNueva: contrasenaNueva,
      ),
      'Contraseña restablecida.',
    );
  }

  Future<void> _cambiarEstadoActivo(PerfilUsuario usuario) async {
    final vaADesactivar = usuario.activo;

    final respuesta = await showDialog<bool>(
      context: context,
      builder: (contextoDelDialogo) => AlertDialog(
        title: Text(
          vaADesactivar
              ? '¿Desactivar esta cuenta?'
              : '¿Reactivar esta cuenta?',
        ),
        content: Text(
          vaADesactivar
              ? '${usuario.nombreCompleto} no podrá iniciar sesión hasta que '
                    'la reactives. Sus solicitudes se conservan.'
              : '${usuario.nombreCompleto} podrá volver a iniciar sesión.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contextoDelDialogo).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(contextoDelDialogo).pop(true),
            child: Text(
              vaADesactivar ? 'Sí, desactivar' : 'Sí, reactivar',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (respuesta != true || !mounted) return;

    await _ejecutarAccion(
      () => ServicioUsuarios.cambiarEstadoActivo(
        idDelUsuario: usuario.id,
        activo: !usuario.activo,
      ),
      vaADesactivar ? 'Cuenta desactivada.' : 'Cuenta reactivada.',
    );
  }

  // ---------------------------------------------------------------
  // Pantalla
  // ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuarios'),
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
              child: Column(
                children: [
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Buscar por nombre o correo',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (valor) => setState(() {
                      _busqueda = valor;
                      _pagina = 0;
                    }),
                  ),
                  const SizedBox(height: 12),
                  SelectorSegmentado<String>(
                    opciones: _opcionesDeFiltro,
                    valorElegido: _filtroElegido,
                    alElegir: (valor) => setState(() {
                      _filtroElegido = valor;
                      _pagina = 0;
                    }),
                  ),
                ],
              ),
            ),
            Expanded(child: _construirLista()),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: BotonPrincipal(
                texto: 'Crear cuenta de técnico',
                icono: Icons.person_add_alt_1_outlined,
                alPresionar: _estaOcupado
                    ? null
                    : _abrirFormularioDeNuevoTecnico,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirLista() {
    return FutureBuilder<List<PerfilUsuario>>(
      future: _futuroDeLosUsuarios,
      builder: (contexto, instantanea) {
        if (instantanea.connectionState != ConnectionState.done) {
          return const EsqueletosDeTarjetas();
        }

        if (instantanea.hasError) {
          final error = instantanea.error;
          return EstadoDeError(
            mensaje: error is ErrorUsuarios
                ? error.mensaje
                : 'Ocurrió un problema al cargar los usuarios.',
            alReintentar: _recargarLaLista,
          );
        }

        final filtrados = _aplicarFiltro(instantanea.data ?? []);
        final totalDePaginas = filtrados.isEmpty
            ? 1
            : (filtrados.length + _usuariosPorPagina - 1) ~/ _usuariosPorPagina;
        final paginaSegura = _pagina >= totalDePaginas
            ? totalDePaginas - 1
            : _pagina;
        final inicio = paginaSegura * _usuariosPorPagina;
        final fin = inicio + _usuariosPorPagina > filtrados.length
            ? filtrados.length
            : inicio + _usuariosPorPagina;
        final usuarios = filtrados.sublist(inicio, fin);

        if (usuarios.isEmpty) {
          return RefreshIndicator(
            onRefresh: _actualizarDeslizando,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                EstadoVacio(
                  icono: Icons.group_outlined,
                  titulo: 'No hay usuarios en este filtro.',
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _actualizarDeslizando,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: usuarios.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, posicion) {
              if (posicion == usuarios.length) {
                return Paginador(
                  paginaActual: paginaSegura,
                  totalDeElementos: filtrados.length,
                  tamanoDePagina: _usuariosPorPagina,
                  alCambiarPagina: (pagina) => setState(() => _pagina = pagina),
                );
              }
              return EntradaEscalonada(
                posicion: posicion,
                child: _construirTarjetaDeUsuario(usuarios[posicion]),
              );
            },
          ),
        );
      },
    );
  }

  Widget _construirTarjetaDeUsuario(PerfilUsuario usuario) {
    final colores = context.coloresTechhelp;
    final esAdministrador = usuario.rol == Roles.administrador;
    final esUnoMismo = usuario.id == widget.perfilDelAdministrador.id;
    final colorDeLaInsignia = usuario.activo
        ? colores.resuelto
        : colores.cancelado;

    return Presionable(
      activo: !esAdministrador,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          // Las cuentas de administrador no se modifican desde la app.
          onTap: (esAdministrador || _estaOcupado)
              ? null
              : () => _mostrarAcciones(usuario),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        esUnoMismo
                            ? '${usuario.nombreCompleto} (tú)'
                            : usuario.nombreCompleto,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        usuario.correo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: colores.textoSecundario,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _nombresDeRol[usuario.rol] ?? usuario.rol,
                        style: TextStyle(
                          fontSize: 13,
                          color: colores.textoSecundario,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorDeLaInsignia.fondo,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    usuario.activo ? 'Activo' : 'Inactivo',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colorDeLaInsignia.texto,
                    ),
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

/// Cuadro de diálogo con un solo campo de texto (nombre o contraseña).
/// Maneja su propio controlador para evitar errores al cerrarse.
class _DialogoDeCampo extends StatefulWidget {
  final String titulo;
  final String etiqueta;
  final String textoInicial;
  final String textoDelBoton;
  final bool esContrasena;
  final String? textoDeAyuda;
  final String? Function(String?) validador;

  const _DialogoDeCampo({
    required this.titulo,
    required this.etiqueta,
    required this.textoInicial,
    required this.textoDelBoton,
    required this.validador,
    this.esContrasena = false,
    this.textoDeAyuda,
  });

  @override
  State<_DialogoDeCampo> createState() => _EstadoDialogoDeCampo();
}

class _EstadoDialogoDeCampo extends State<_DialogoDeCampo> {
  final _claveDelFormulario = GlobalKey<FormState>();
  late final TextEditingController _controlador = TextEditingController(
    text: widget.textoInicial,
  );

  bool _ocultarTexto = true;

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  void _confirmar() {
    if (!_claveDelFormulario.currentState!.validate()) return;
    Navigator.of(context).pop(_controlador.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      content: Form(
        key: _claveDelFormulario,
        child: TextFormField(
          controller: _controlador,
          autofocus: true,
          obscureText: widget.esContrasena && _ocultarTexto,
          autocorrect: false,
          enableSuggestions: !widget.esContrasena,
          textCapitalization: widget.esContrasena
              ? TextCapitalization.none
              : TextCapitalization.words,
          onFieldSubmitted: (_) => _confirmar(),
          decoration: InputDecoration(
            labelText: widget.etiqueta,
            helperText: widget.textoDeAyuda,
            suffixIcon: widget.esContrasena
                ? IconButton(
                    tooltip: _ocultarTexto
                        ? 'Mostrar contraseña'
                        : 'Ocultar contraseña',
                    icon: Icon(
                      _ocultarTexto
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _ocultarTexto = !_ocultarTexto),
                  )
                : null,
          ),
          validator: widget.validador,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: _confirmar,
          child: Text(
            widget.textoDelBoton,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
