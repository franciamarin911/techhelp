import 'package:techhelp/utils/constantes_app.dart';
/// Reglas para validar lo que escribe la persona en los formularios.
/// Cada función devuelve un mensaje de error, o null si el dato es válido.
class Validaciones {
  /// Cuenta los caracteres igual que la base de datos (códigos Unicode).
  /// Un emoji puede valer más de 1, igual que en Supabase.
  static int contarCaracteres(String texto) => texto.runes.length;

  // ---- Inicio de sesión ----

  static String? validarCorreo(String? valorEscrito) {
    final correo = (valorEscrito ?? '').trim();

    if (correo.isEmpty) {
      return 'Escribe tu correo.';
    }

    final formatoDeCorreo = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!formatoDeCorreo.hasMatch(correo)) {
      return 'Escribe un correo válido, por ejemplo nombre@ejemplo.com';
    }

    return null;
  }

  static String? validarContrasena(String? valorEscrito) {
    if (valorEscrito == null || valorEscrito.isEmpty) {
      return 'Escribe tu contraseña.';
    }
    return null;
  }

  // ---- Nueva solicitud ----
  // Los límites son los mismos que tienen los "check" de la base de datos.

  static String? validarTitulo(String? valorEscrito) {
    return _validarTexto(
      valorEscrito,
      mensajeSiEstaVacio: 'Escribe un título para la solicitud.',
      nombreDelCampo: 'El título',
      minimoDeCaracteres: 5,
      maximoDeCaracteres: 80,
    );
  }

  static String? validarDescripcion(String? valorEscrito) {
    return _validarTexto(
      valorEscrito,
      mensajeSiEstaVacio: 'Describe el problema.',
      nombreDelCampo: 'La descripción',
      minimoDeCaracteres: 10,
      maximoDeCaracteres: 500,
    );
  }

  static String? validarUbicacion(String? valorEscrito) {
    return _validarTexto(
      valorEscrito,
      mensajeSiEstaVacio: 'Indica dónde está el problema.',
      nombreDelCampo: 'La ubicación',
      minimoDeCaracteres: 3,
      maximoDeCaracteres: 80,
    );
  }

  /// Para listas desplegables: la persona debe haber elegido una opción.
  static String? validarOpcionElegida(String? opcionElegida) {
    if (opcionElegida == null || opcionElegida.isEmpty) {
      return 'Selecciona una opción.';
    }
    return null;
  }

    // ---- Registro y contraseñas ----

  static String? validarCorreoInstitucional(String? valorEscrito) {
    final errorDeFormato = validarCorreo(valorEscrito);
    if (errorDeFormato != null) return errorDeFormato;

    final dominioEscrito = valorEscrito!.trim().toLowerCase().split('@').last;

    if (!DominiosPermitidos.registro.contains(dominioEscrito)) {
      return 'Usa tu correo institucional, por ejemplo '
          'juan.perez@${DominiosPermitidos.ejemplo}';
    }

    return null;
  }

  static String? validarNombreCompleto(String? valorEscrito) {
    return _validarTexto(
      valorEscrito,
      mensajeSiEstaVacio: 'Escribe tu nombre completo.',
      nombreDelCampo: 'El nombre',
      minimoDeCaracteres: 2,
      maximoDeCaracteres: 80,
    );
  }

  /// Contraseña al crear o cambiar: mínimo 8, con letras y números.
  static String? validarContrasenaNueva(String? valorEscrito) {
    final contrasena = valorEscrito ?? '';

    if (contrasena.isEmpty) {
      return 'Crea una contraseña.';
    }
    if (contrasena.length < 8) {
      return 'Debe tener al menos 8 caracteres.';
    }
    if (contrasena.length > 72) {
      return 'No puede pasar de 72 caracteres.';
    }

    final tieneLetras = RegExp(r'[A-Za-z]').hasMatch(contrasena);
    final tieneNumeros = RegExp(r'[0-9]').hasMatch(contrasena);
    if (!tieneLetras || !tieneNumeros) {
      return 'Debe incluir letras y números.';
    }

    return null;
  }

  static String? validarConfirmacionDeContrasena(
    String? confirmacionEscrita,
    String contrasenaOriginal,
  ) {
    if (confirmacionEscrita == null || confirmacionEscrita.isEmpty) {
      return 'Repite la contraseña.';
    }
    if (confirmacionEscrita != contrasenaOriginal) {
      return 'Las contraseñas no coinciden.';
    }
    return null;
  }

  static String? _validarTexto(
    String? valorEscrito, {
    required String mensajeSiEstaVacio,
    required String nombreDelCampo,
    required int minimoDeCaracteres,
    required int maximoDeCaracteres,
  }) {
    final texto = (valorEscrito ?? '').trim();

    if (texto.isEmpty) {
      return mensajeSiEstaVacio;
    }

    if (contarCaracteres(texto) < minimoDeCaracteres) {
      return '$nombreDelCampo debe tener al menos $minimoDeCaracteres '
          'caracteres.';
    }

    if (contarCaracteres(texto) > maximoDeCaracteres) {
      return '$nombreDelCampo no puede pasar de $maximoDeCaracteres '
          'caracteres.';
    }

    return null;
  }
}
