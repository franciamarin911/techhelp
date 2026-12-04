import 'package:material_ui/material_ui.dart';

/// Cuadro de diálogo con un solo campo de texto. Devuelve el texto escrito,
/// o null si se cancela. Maneja su propio controlador para evitar errores.
class DialogoDeCampo extends StatefulWidget {
  final String titulo;
  final String etiqueta;
  final String textoInicial;
  final String textoDelBoton;
  final String? Function(String?) validador;

  const DialogoDeCampo({
    super.key,
    required this.titulo,
    required this.etiqueta,
    required this.textoInicial,
    required this.textoDelBoton,
    required this.validador,
  });

  @override
  State<DialogoDeCampo> createState() => _EstadoDialogoDeCampo();
}

class _EstadoDialogoDeCampo extends State<DialogoDeCampo> {
  final _claveDelFormulario = GlobalKey<FormState>();
  late final TextEditingController _controlador =
      TextEditingController(text: widget.textoInicial);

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
          textCapitalization: TextCapitalization.sentences,
          onFieldSubmitted: (_) => _confirmar(),
          decoration: InputDecoration(labelText: widget.etiqueta),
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