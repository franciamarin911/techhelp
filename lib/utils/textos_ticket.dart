import 'package:techhelp/services/catalogo_categorias.dart';
import 'package:techhelp/utils/constantes_app.dart';

/// Convierte los valores guardados en la base de datos
/// (por ejemplo "en_proceso") en textos legibles ("En proceso").
class TextosTicket {
  TextosTicket._();

  static const Map<String, String> estadosVisibles = {
    EstadosTicket.pendiente: 'Pendiente',
    EstadosTicket.asignado: 'Asignado',
    EstadosTicket.enProceso: 'En proceso',
    EstadosTicket.resuelto: 'Resuelto',
    EstadosTicket.cancelado: 'Cancelado',
  };

  static const Map<String, String> prioridadesVisibles = {
    PrioridadesTicket.baja: 'Baja',
    PrioridadesTicket.media: 'Media',
    PrioridadesTicket.alta: 'Alta',
  };

  static String estado(String clave) => estadosVisibles[clave] ?? clave;

  static String prioridad(String clave) => prioridadesVisibles[clave] ?? clave;

  static String categoria(String clave) => CatalogoCategorias.nombreDe(clave);

  /// Siguiente estado permitido según el flujo de atención.
  /// Devuelve null si ya no hay un paso siguiente (por ejemplo "resuelto").
  /// Nota: de "pendiente" a "asignado" se pasa tomando la solicitud.
  static String? estadoSiguiente(String estadoActual) {
    switch (estadoActual) {
      case EstadosTicket.asignado:
        return EstadosTicket.enProceso;
      case EstadosTicket.enProceso:
        return EstadosTicket.resuelto;
      default:
        return null;
    }
  }

  /// Texto del botón que lleva al estado siguiente.
  static String textoDelBotonParaAvanzarA(String estadoNuevo) {
    switch (estadoNuevo) {
      case EstadosTicket.enProceso:
        return 'Comenzar atención (pasar a En proceso)';
      case EstadosTicket.resuelto:
        return 'Marcar como resuelto';
      default:
        return 'Actualizar estado';
    }
  }
}