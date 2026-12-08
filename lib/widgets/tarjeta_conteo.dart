import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/tema_app.dart';
import 'package:techhelp/widgets/contador_animado.dart';
import 'package:techhelp/widgets/panel_cristal.dart';

/// Indicador con un título en letra de panel y una cantidad que sube animada.
class TarjetaConteo extends StatelessWidget {
  final String titulo;
  final int cantidad;
  final Color colorDelNumero;

  const TarjetaConteo({
    super.key,
    required this.titulo,
    required this.cantidad,
    required this.colorDelNumero,
  });

  @override
  Widget build(BuildContext context) {
    return PanelCristal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo.toUpperCase(),
            style: EstiloHud.etiqueta(
              context.coloresTechhelp.textoSecundario,
              tamano: 10.5,
            ),
          ),
          const SizedBox(height: 6),
          ContadorAnimado(
            valor: cantidad,
            estilo: EstiloHud.numero(colorDelNumero),
          ),
        ],
      ),
    );
  }
}