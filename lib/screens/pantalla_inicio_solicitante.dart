import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/perfil_usuario.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/screens/pantalla_detalle_ticket.dart';
import 'package:techhelp/screens/pantalla_nuevo_ticket.dart';
import 'package:techhelp/services/servicio_fotos.dart';
import 'package:techhelp/services/servicio_tickets.dart';
import 'package:techhelp/utils/filtro_solicitudes.dart';
import 'package:techhelp/utils/navegacion.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/widgets/boton_principal.dart';
import 'package:techhelp/widgets/boton_tema.dart';
import 'package:techhelp/widgets/esqueletos.dart';
import 'package:techhelp/widgets/estados_de_pantalla.dart';
import 'package:techhelp/widgets/lista_paginada_de_solicitudes.dart';
import 'package:techhelp/widgets/tarjeta_ticket.dart';

class PantallaInicioSolicitante extends StatefulWidget {
  final PerfilUsuario perfil;

  const PantallaInicioSolicitante({super.key, required this.perfil});

  @override
  State<PantallaInicioSolicitante> createState() =>
      _EstadoPantallaInicioSolicitante();
}

class _EstadoPantallaInicioSolicitante
    extends State<PantallaInicioSolicitante> {
  late Future<List<Ticket>> _futuroDeLosTickets;
  final ControladorDeLista _controladorDeLista = ControladorDeLista();

  @override
  void initState() {
    super.initState();
    _futuroDeLosTickets = ServicioTickets.listarMisTickets();
  }

  @override
  void dispose() {
    _controladorDeLista.dispose();
    super.dispose();
  }

  void _recargarLaLista() {
    setState(() {
      _futuroDeLosTickets = ServicioTickets.listarMisTickets();
    });
  }

  /// Se usa al deslizar hacia abajo: espera a que termine la carga.
  Future<void> _actualizarDeslizando() async {
    _recargarLaLista();
    try {
      await _futuroDeLosTickets;
    } catch (_) {
      // El error ya se muestra en pantalla; aquí solo se termina el giro.
    }
  }

  Future<void> _abrirDetalle(Ticket ticket) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PantallaDetalleTicket(
          idDelTicket: ticket.id,
          perfil: widget.perfil,
        ),
      ),
    );

    if (!mounted) return;
    _recargarLaLista();
  }

  Future<void> _abrirFormularioDeNuevaSolicitud() async {
    final fotosQueFallaron = await Navigator.of(context).push<int>(
      MaterialPageRoute(builder: (_) => const PantallaNuevoTicket()),
    );

    // null = la persona canceló y no se creó nada.
    if (fotosQueFallaron == null || !mounted) return;

    _recargarLaLista();

    final motivo = ServicioFotos.ultimoError;
    final mensaje = fotosQueFallaron == 0
        ? 'Solicitud enviada correctamente.'
        : 'Solicitud enviada, pero $fotosQueFallaron foto(s) no se pudieron '
            'subir.${motivo == null ? '' : ' $motivo'} '
            'Puedes agregarlas desde el detalle.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis solicitudes'),
        actions: [
          const BotonTema(),
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _recargarLaLista,
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: Icon(Icons.logout, color: Theme.of(context).colorScheme.error),
            onPressed: () => cerrarSesionYVolverAlLogin(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _construirContenidoDeLaLista()),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: BotonPrincipal(
                texto: 'Nueva solicitud',
                icono: Icons.add,
                alPresionar: _abrirFormularioDeNuevaSolicitud,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirContenidoDeLaLista() {
    return FutureBuilder<List<Ticket>>(
      future: _futuroDeLosTickets,
      builder: (contexto, instantanea) {
        if (instantanea.connectionState != ConnectionState.done) {
          return const EsqueletosDeTarjetas();
        }

        if (instantanea.hasError) {
          final error = instantanea.error;
          return EstadoDeError(
            mensaje: error is ErrorTickets
                ? error.mensaje
                : 'Ocurrió un problema al cargar tus solicitudes.',
            alReintentar: _recargarLaLista,
          );
        }

        return ListaPaginadaDeSolicitudes(
          controlador: _controladorDeLista,
          tickets: instantanea.data ?? [],
          alActualizar: _actualizarDeslizando,
          tituloSiNoHay: 'Aún no tienes solicitudes.',
          detalleSiNoHay: 'Toca "Nueva solicitud" para pedir ayuda técnica.',
          encabezado: Text(
            'Hola, ${widget.perfil.nombreCompleto}',
            style: TextStyle(
              fontSize: 15,
              color: context.coloresTechhelp.textoSecundario,
            ),
          ),
          constructorDeTarjeta: (ticket) => TarjetaTicket(
            ticket: ticket,
            alTocar: () => _abrirDetalle(ticket),
          ),
        );
      },
    );
  }
}