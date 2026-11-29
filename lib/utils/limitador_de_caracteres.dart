import 'package:flutter/services.dart';

/// Impide escribir o pegar más caracteres del máximo permitido,
/// contándolos igual que la base de datos (códigos Unicode).
class LimitadorDeCaracteres extends TextInputFormatter {
  final int maximoDeCaracteres;

  const LimitadorDeCaracteres(this.maximoDeCaracteres);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue valorAnterior,
    TextEditingValue valorNuevo,
  ) {
    final codigosDelTexto = valorNuevo.text.runes.toList();

    if (codigosDelTexto.length <= maximoDeCaracteres) {
      return valorNuevo;
    }

    // Si se pegó un texto demasiado largo, se recorta al máximo.
    final textoRecortado = String.fromCharCodes(
      codigosDelTexto.take(maximoDeCaracteres),
    );

    return TextEditingValue(
      text: textoRecortado,
      selection: TextSelection.collapsed(offset: textoRecortado.length),
    );
  }
}