import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/foto_ticket.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/widgets/esqueletos.dart';
import 'package:techhelp/widgets/selector_de_fotos.dart';

/// Pantalla completa para ver una foto con zoom.
class VisorDeFoto extends StatelessWidget {
  final String url;

  const VisorDeFoto({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Foto'),
      ),
      body: SafeArea(
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          child: Center(
            child: Image.network(
              url,
              fit: BoxFit.contain,
              loadingBuilder: (contexto, imagen, progreso) {
                if (progreso == null) return imagen;
                return const Center(child: CircularProgressIndicator());
              },
              errorBuilder: (contexto, error, traza) => const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No se pudo cargar la foto.',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fotos guardadas de una solicitud. Se pueden ampliar y, si hay permiso,
/// agregar o quitar.
class GaleriaDeFotos extends StatelessWidget {
  final List<FotoTicket> fotos;
  final int maximo;
  final bool puedeAgregar;
  final bool puedeQuitar;
  final bool estaOcupada;
  final VoidCallback? alAgregar;
  final ValueChanged<FotoTicket>? alQuitar;

  const GaleriaDeFotos({
    super.key,
    required this.fotos,
    required this.maximo,
    required this.puedeAgregar,
    required this.puedeQuitar,
    required this.estaOcupada,
    this.alAgregar,
    this.alQuitar,
  });

  @override
  Widget build(BuildContext context) {
    final mostrarCasillaDeAgregar = puedeAgregar && fotos.length < maximo;

    return Row(
      children: [
        for (var posicion = 0; posicion < maximo; posicion++) ...[
          if (posicion > 0) const SizedBox(width: 10),
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: _construirCasilla(context, posicion, mostrarCasillaDeAgregar),
            ),
          ),
        ],
      ],
    );
  }

  Widget _construirCasilla(
    BuildContext context,
    int posicion,
    bool mostrarCasillaDeAgregar,
  ) {
    final colores = context.coloresTechhelp;
    final esquema = Theme.of(context).colorScheme;

    if (posicion < fotos.length) {
      final foto = fotos[posicion];

      return Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => VisorDeFoto(url: foto.url)),
              ),
              child: Image.network(
                foto.urlMiniatura,
                fit: BoxFit.cover,
                loadingBuilder: (contexto, imagen, progreso) {
                  if (progreso == null) return imagen;
                  return const CajaEsqueleto(alto: double.infinity, radio: 16);
                },
                errorBuilder: (contexto, error, traza) => Container(
                  color: colores.superficieSuave,
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: colores.textoSecundario,
                  ),
                ),
              ),
            ),
          ),
          if (puedeQuitar)
            Positioned(
              top: 4,
              right: 4,
              child: BotonCircularSobreFoto(
                icono: Icons.delete_outline,
                descripcion: 'Quitar foto',
                alPresionar:
                    estaOcupada ? null : () => alQuitar?.call(foto),
              ),
            ),
        ],
      );
    }

    if (posicion == fotos.length && mostrarCasillaDeAgregar) {
      return InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: estaOcupada ? null : alAgregar,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colores.borde, width: 1.5),
            color: colores.superficieTarjeta,
          ),
          child: estaOcupada
              ? const Center(
                  child: SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                )
              : Icon(Icons.add_a_photo_outlined, color: esquema.primary),
        ),
      );
    }

    // Casilla vacía sin acción (solo mantiene el tamaño de la fila).
    return const SizedBox.shrink();
  }
}