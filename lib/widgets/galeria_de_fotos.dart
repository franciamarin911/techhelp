import 'package:material_ui/material_ui.dart';
import 'package:techhelp/models/foto_ticket.dart';
import 'package:techhelp/utils/movimiento.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/widgets/esqueletos.dart';
import 'package:techhelp/widgets/selector_de_fotos.dart';

/// Abre el visor a pantalla completa en la foto indicada.
void abrirVisorDeFotos(
  BuildContext contexto,
  List<FotoTicket> fotos,
  int posicion,
) {
  Navigator.of(contexto).push(
    MaterialPageRoute(
      builder: (_) => VisorDeFotos(fotos: fotos, posicionInicial: posicion),
    ),
  );
}

Widget _flecha(IconData icono, String descripcion, VoidCallback alPresionar) {
  return Material(
    color: Colors.black54,
    shape: const CircleBorder(),
    child: IconButton(
      tooltip: descripcion,
      icon: Icon(icono, color: Colors.white),
      onPressed: alPresionar,
    ),
  );
}

Widget _imagenDeRed(String url, {BoxFit ajuste = BoxFit.cover}) {
  return Image.network(
    url,
    fit: ajuste,
    loadingBuilder: (contexto, imagen, progreso) {
      if (progreso == null) return imagen;
      return const CajaEsqueleto(alto: double.infinity, radio: 0);
    },
    errorBuilder: (contexto, error, traza) => Container(
      color: contexto.coloresTechhelp.superficieSuave,
      child: Icon(
        Icons.broken_image_outlined,
        color: contexto.coloresTechhelp.textoSecundario,
      ),
    ),
  );
}

/// Pantalla completa: se pasa de foto en foto y se puede hacer zoom.
class VisorDeFotos extends StatefulWidget {
  final List<FotoTicket> fotos;
  final int posicionInicial;

  const VisorDeFotos({
    super.key,
    required this.fotos,
    this.posicionInicial = 0,
  });

  @override
  State<VisorDeFotos> createState() => _EstadoVisorDeFotos();
}

class _EstadoVisorDeFotos extends State<VisorDeFotos> {
  late final PageController _controlador =
      PageController(initialPage: widget.posicionInicial);
  late int _actual = widget.posicionInicial;

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  void _ir(int posicion) {
    _controlador.animateToPage(
      posicion,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.fotos.length;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          'FOTO ${_actual + 1} DE $total',
          style: EstiloHud.etiqueta(Colors.white, tamano: 13),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  PageView.builder(
                    controller: _controlador,
                    itemCount: total,
                    onPageChanged: (posicion) =>
                        setState(() => _actual = posicion),
                    itemBuilder: (contexto, posicion) => InteractiveViewer(
                      minScale: 1,
                      maxScale: 5,
                      child: Center(
                        child: Image.network(
                          widget.fotos[posicion].urlGrande,
                          fit: BoxFit.contain,
                          loadingBuilder: (contexto, imagen, progreso) {
                            if (progreso == null) return imagen;
                            final bytesTotales = progreso.expectedTotalBytes;
                            return Center(
                              child: CircularProgressIndicator(
                                value: bytesTotales == null
                                    ? null
                                    : progreso.cumulativeBytesLoaded /
                                        bytesTotales,
                              ),
                            );
                          },
                          errorBuilder: (contexto, error, traza) =>
                              const Padding(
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
                  if (_actual > 0)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _flecha(
                          Icons.chevron_left,
                          'Foto anterior',
                          () => _ir(_actual - 1),
                        ),
                      ),
                    ),
                  if (_actual < total - 1)
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _flecha(
                          Icons.chevron_right,
                          'Foto siguiente',
                          () => _ir(_actual + 1),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (total > 1)
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var posicion = 0; posicion < total; posicion++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: posicion == _actual ? 22 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: posicion == _actual
                              ? Colors.white
                              : Colors.white38,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Fotos del detalle: imagen grande, contador y miniaturas para saltar.
class CarruselDeFotos extends StatefulWidget {
  final List<FotoTicket> fotos;

  const CarruselDeFotos({super.key, required this.fotos});

  @override
  State<CarruselDeFotos> createState() => _EstadoCarruselDeFotos();
}

class _EstadoCarruselDeFotos extends State<CarruselDeFotos> {
  final PageController _controlador = PageController();
  int _actual = 0;

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  void _ir(int posicion) {
    _controlador.animateToPage(
      posicion,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colores = context.coloresTechhelp;
    final total = widget.fotos.length;
    final duracion = Movimiento.duracion(context, Movimiento.normal);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                PageView.builder(
                  controller: _controlador,
                  itemCount: total,
                  onPageChanged: (posicion) =>
                      setState(() => _actual = posicion),
                  itemBuilder: (contexto, posicion) => GestureDetector(
                    onTap: () =>
                        abrirVisorDeFotos(context, widget.fotos, posicion),
                    child: _imagenDeRed(widget.fotos[posicion].urlParaCarrusel),
                  ),
                ),
                const Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.center,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.black54],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  bottom: 10,
                  child: IgnorePointer(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.zoom_out_map,
                          size: 16,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'TOCA PARA AMPLIAR',
                          style: EstiloHud.etiqueta(Colors.white, tamano: 10),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 10,
                  child: IgnorePointer(
                    child: Text(
                      '${_actual + 1}/$total',
                      style: EstiloHud.etiqueta(Colors.white, tamano: 12),
                    ),
                  ),
                ),
                if (_actual > 0)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: _flecha(
                        Icons.chevron_left,
                        'Foto anterior',
                        () => _ir(_actual - 1),
                      ),
                    ),
                  ),
                if (_actual < total - 1)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: _flecha(
                        Icons.chevron_right,
                        'Foto siguiente',
                        () => _ir(_actual + 1),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (total > 1) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              for (var posicion = 0; posicion < total; posicion++)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _ir(posicion),
                    child: AnimatedContainer(
                      duration: duracion,
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: posicion == _actual
                              ? colores.acento
                              : colores.borde,
                          width: posicion == _actual ? 2 : 1,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: _imagenDeRed(widget.fotos[posicion].urlMiniatura),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Fotos de una solicitud al editar: se pueden ampliar, agregar y quitar.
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
              child: _construirCasilla(
                context,
                posicion,
                mostrarCasillaDeAgregar,
              ),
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
              onTap: () => abrirVisorDeFotos(context, fotos, posicion),
              child: _imagenDeRed(foto.urlMiniatura),
            ),
          ),
          if (puedeQuitar)
            Positioned(
              top: 4,
              right: 4,
              child: BotonCircularSobreFoto(
                icono: Icons.delete_outline,
                descripcion: 'Quitar foto',
                alPresionar: estaOcupada ? null : () => alQuitar?.call(foto),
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
            border: Border.all(color: esquema.primary, width: 1.5),
            color: colores.superficieSuave,
          ),
          child: estaOcupada
              ? const Center(
                  child: SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_a_photo_outlined, color: esquema.primary),
                    const SizedBox(height: 6),
                    Text(
                      'AGREGAR',
                      style: EstiloHud.etiqueta(esquema.primary, tamano: 10),
                    ),
                  ],
                ),
        ),
      );
    }

    // Casilla vacía sin acción (solo mantiene el tamaño de la fila).
    return const SizedBox.shrink();
  }
}