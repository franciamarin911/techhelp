import 'dart:math' as matematicas;

import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/tema_app.dart';

/// Contador "1–10 de 37" con botones para pasar de página.
class Paginador extends StatelessWidget {
  /// Página actual, empezando en 0.
  final int paginaActual;
  final int totalDeElementos;
  final int tamanoDePagina;
  final ValueChanged<int> alCambiarPagina;

  const Paginador({
    super.key,
    required this.paginaActual,
    required this.totalDeElementos,
    required this.tamanoDePagina,
    required this.alCambiarPagina,
  });

  @override
  Widget build(BuildContext context) {
    final colores = context.coloresTechhelp;

    final totalDePaginas = totalDeElementos == 0
        ? 1
        : (totalDeElementos + tamanoDePagina - 1) ~/ tamanoDePagina;
    final primero = totalDeElementos == 0 ? 0 : paginaActual * tamanoDePagina + 1;
    final ultimo = matematicas.min(
      (paginaActual + 1) * tamanoDePagina,
      totalDeElementos,
    );

    final contador = Text(
      '$primero–$ultimo de $totalDeElementos',
      style: EstiloHud.etiqueta(colores.textoSecundario),
    );

    if (totalDePaginas <= 1) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: contador,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: contador),
          IconButton(
            tooltip: 'Página anterior',
            icon: const Icon(Icons.chevron_left),
            onPressed:
                paginaActual > 0 ? () => alCambiarPagina(paginaActual - 1) : null,
          ),
          Text(
            '${paginaActual + 1} / $totalDePaginas',
            style: EstiloHud.etiqueta(colores.acento),
          ),
          IconButton(
            tooltip: 'Página siguiente',
            icon: const Icon(Icons.chevron_right),
            onPressed: paginaActual < totalDePaginas - 1
                ? () => alCambiarPagina(paginaActual + 1)
                : null,
          ),
        ],
      ),
    );
  }
}