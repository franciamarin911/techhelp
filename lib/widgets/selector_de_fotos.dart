import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/foto_ticket.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/utils/plataforma.dart';

/// Pregunta si la foto viene de la cámara o de la galería.
/// Devuelve null si la persona cierra el menú.
Future<ImageSource?> pedirOrigenDeFoto(BuildContext contexto) {
  // En web y Windows no hay cámara integrada: se abre el selector de archivos.
  // (En un celular, el navegador ofrece la cámara dentro de ese selector.)
  if (Plataforma.esWeb || Plataforma.esWindows) {
    return Future.value(ImageSource.gallery);
  }
  return showModalBottomSheet<ImageSource>(
    context: contexto,
    showDragHandle: true,
    builder: (contextoDeLaHoja) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Tomar foto'),
            onTap: () => Navigator.of(contextoDeLaHoja).pop(ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Elegir de la galería'),
            onTap: () =>
                Navigator.of(contextoDeLaHoja).pop(ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
}

/// Pequeño botón redondo para quitar una foto.
class BotonCircularSobreFoto extends StatelessWidget {
  final IconData icono;
  final String descripcion;
  final VoidCallback? alPresionar;

  const BotonCircularSobreFoto({
    super.key,
    required this.icono,
    required this.descripcion,
    required this.alPresionar,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: descripcion,
      child: Material(
        color: Colors.black54,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: alPresionar,
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Icon(icono, size: 16, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

/// Casillas para las fotos que se van a enviar con una solicitud nueva.
class SelectorDeFotos extends StatelessWidget {
  final List<ImagenElegida> fotos;
  final int maximo;
  final bool habilitado;
  final VoidCallback alAgregar;
  final ValueChanged<int> alQuitar;

  const SelectorDeFotos({
    super.key,
    required this.fotos,
    required this.maximo,
    required this.habilitado,
    required this.alAgregar,
    required this.alQuitar,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var posicion = 0; posicion < maximo; posicion++) ...[
          if (posicion > 0) const SizedBox(width: 10),
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: _construirCasilla(context, posicion),
            ),
          ),
        ],
      ],
    );
  }

  Widget _construirCasilla(BuildContext context, int posicion) {
    final colores = context.coloresTechhelp;
    final esquema = Theme.of(context).colorScheme;

    if (posicion < fotos.length) {
      return Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(fotos[posicion].bytes, fit: BoxFit.cover),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: BotonCircularSobreFoto(
              icono: Icons.close,
              descripcion: 'Quitar foto',
              alPresionar: habilitado ? () => alQuitar(posicion) : null,
            ),
          ),
        ],
      );
    }

    final esLaSiguienteLibre = posicion == fotos.length;

    return Opacity(
      opacity: esLaSiguienteLibre && habilitado ? 1 : 0.4,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: esLaSiguienteLibre && habilitado ? alAgregar : null,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colores.borde, width: 1.5),
            color: colores.superficieTarjeta,
          ),
          child: Icon(
            Icons.add_a_photo_outlined,
            color: esLaSiguienteLibre
                ? esquema.primary
                : colores.textoSecundario,
          ),
        ),
      ),
    );
  }
}
