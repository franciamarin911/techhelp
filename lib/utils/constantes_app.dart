import 'package:techhelp/utils/plataforma.dart';
// Valores fijos de la app. Deben escribirse EXACTAMENTE igual que en la
// base de datos de Supabase (sin tildes, en minúscula).

class Roles {
  static const String solicitante = 'solicitante';
  static const String tecnico = 'tecnico';
  static const String administrador = 'administrador';
}

class EstadosTicket {
  static const String pendiente = 'pendiente';
  static const String asignado = 'asignado';
  static const String enProceso = 'en_proceso';
  static const String resuelto = 'resuelto';
  static const String cancelado = 'cancelado';
}

class PrioridadesTicket {
  static const String baja = 'baja';
  static const String media = 'media';
  static const String alta = 'alta';
}

class CategoriasTicket {
  /// Clave guardada en la base de datos -> texto que ve la persona.
  static const Map<String, String> nombresVisibles = {
    'computadora': 'Computadora',
    'proyector': 'Proyector',
    'red_wifi': 'Red / Wi-Fi',
    'impresora': 'Impresora',
    'software': 'Software',
    'otro': 'Otro',
  };
}

/// Dominios de correo con permiso de registro.
/// Deben coincidir con la función dominios_permitidos() de Supabase.
class DominiosPermitidos {
  DominiosPermitidos._();

  static const List<String> registro = [
    'est.univalle.edu',
    // 'gmail.com', // Descomenta SOLO para pruebas (y en la base también).
  ];

  /// Dominio que se muestra como ejemplo a la persona.
  static const String ejemplo = 'est.univalle.edu';
}

/// Direcciones a las que regresa la app desde los enlaces del correo.
/// Direcciones a las que regresa la app desde los enlaces del correo.
class EnlacesApp {
  EnlacesApp._();

  /// Dirección publicada de la web. La completarás en la Parte F.
  static const String direccionWeb = 'https://techhelp-six.vercel.app';

  static String get confirmacionDeRegistro {
    if (Plataforma.esWeb) return '${Uri.base.origin}/';
    if (Plataforma.esWindows) return '$direccionWeb/';
    return 'techhelp://callback/confirmar';
  }

  static String get recuperacionDeContrasena {
    if (Plataforma.esWeb) return '${Uri.base.origin}/';
    return 'techhelp://callback/recuperar';
  }
}

/// Reglas de negocio que la app muestra. Deben coincidir con la base de datos.
class ReglasDeNegocio {
  ReglasDeNegocio._();

  /// Tiempo que tiene un técnico para liberar una solicitud que aceptó.
  /// Debe coincidir con la función plazo_liberacion() de Supabase.
  static const Duration plazoParaLiberar = Duration(minutes: 30);
}