import 'package:flutter/foundation.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/utils/constantes_app.dart';

enum RangoDeFechas { todas, hoy, ultimosSieteDias, ultimosTreintaDias }

enum OrdenDeSolicitudes { masRecientes, masAntiguas, prioridad }

/// Todo lo que la persona eligió para buscar, filtrar y ordenar.
class FiltroSolicitudes {
  static const String valorTodos = 'todos';
  static const int tamanoDePagina = 10;

  static const Map<RangoDeFechas, String> rangosVisibles = {
    RangoDeFechas.todas: 'Cualquier fecha',
    RangoDeFechas.hoy: 'Hoy',
    RangoDeFechas.ultimosSieteDias: 'Últimos 7 días',
    RangoDeFechas.ultimosTreintaDias: 'Últimos 30 días',
  };

  static const Map<OrdenDeSolicitudes, String> ordenesVisibles = {
    OrdenDeSolicitudes.masRecientes: 'Más recientes',
    OrdenDeSolicitudes.masAntiguas: 'Más antiguas',
    OrdenDeSolicitudes.prioridad: 'Prioridad alta primero',
  };

  final String busqueda;
  final String estado;
  final String categoria;
  final RangoDeFechas rango;
  final OrdenDeSolicitudes orden;

  const FiltroSolicitudes({
    this.busqueda = '',
    this.estado = valorTodos,
    this.categoria = valorTodos,
    this.rango = RangoDeFechas.todas,
    this.orden = OrdenDeSolicitudes.masRecientes,
  });

  bool get hayFiltrosActivos =>
      busqueda.trim().isNotEmpty ||
      estado != valorTodos ||
      categoria != valorTodos ||
      rango != RangoDeFechas.todas;

  FiltroSolicitudes copiarCon({
    String? busqueda,
    String? estado,
    String? categoria,
    RangoDeFechas? rango,
    OrdenDeSolicitudes? orden,
  }) {
    return FiltroSolicitudes(
      busqueda: busqueda ?? this.busqueda,
      estado: estado ?? this.estado,
      categoria: categoria ?? this.categoria,
      rango: rango ?? this.rango,
      orden: orden ?? this.orden,
    );
  }

  /// Devuelve las solicitudes que cumplen todo lo elegido, ya ordenadas.
  List<Ticket> aplicar(List<Ticket> tickets, {DateTime? ahora}) {
    final momento = ahora ?? DateTime.now();
    final textoBuscado = _normalizar(busqueda.trim());
    final desde = _inicioDelRango(momento);

    final resultado = tickets.where((ticket) {
      if (estado != valorTodos && ticket.estado != estado) return false;
      if (categoria != valorTodos && ticket.categoria != categoria) {
        return false;
      }
      if (desde != null && ticket.creadoEn.isBefore(desde)) return false;
      if (textoBuscado.isNotEmpty) {
        final texto = _normalizar(
          '${ticket.titulo} ${ticket.descripcion} ${ticket.ubicacion}',
        );
        if (!texto.contains(textoBuscado)) return false;
      }
      return true;
    }).toList();

    resultado.sort(_comparar);
    return resultado;
  }

  DateTime? _inicioDelRango(DateTime ahora) {
    switch (rango) {
      case RangoDeFechas.hoy:
        return DateTime(ahora.year, ahora.month, ahora.day);
      case RangoDeFechas.ultimosSieteDias:
        return ahora.subtract(const Duration(days: 7));
      case RangoDeFechas.ultimosTreintaDias:
        return ahora.subtract(const Duration(days: 30));
      case RangoDeFechas.todas:
        return null;
    }
  }

  int _comparar(Ticket a, Ticket b) {
    if (orden == OrdenDeSolicitudes.masAntiguas) {
      return a.creadoEn.compareTo(b.creadoEn);
    }
    if (orden == OrdenDeSolicitudes.prioridad) {
      final diferencia = _peso(a.prioridad) - _peso(b.prioridad);
      return diferencia != 0 ? diferencia : b.creadoEn.compareTo(a.creadoEn);
    }
    return b.creadoEn.compareTo(a.creadoEn);
  }

  static int _peso(String prioridad) {
    if (prioridad == PrioridadesTicket.alta) return 0;
    if (prioridad == PrioridadesTicket.media) return 1;
    return 2;
  }

  /// Minúsculas y sin tildes, para que "camara" encuentre "cámara".
  static String _normalizar(String texto) {
    const conTilde = 'áàäâéèëêíìïîóòöôúùüûñ';
    const sinTilde = 'aaaaeeeeiiiioooouuuun';
    var resultado = texto.toLowerCase();
    for (var posicion = 0; posicion < conTilde.length; posicion++) {
      resultado = resultado.replaceAll(conTilde[posicion], sinTilde[posicion]);
    }
    return resultado;
  }
}

/// Guarda el filtro y la página de una lista. Vive en la pantalla, así que
/// se conserva aunque la lista se recargue.
class ControladorDeLista extends ChangeNotifier {
  FiltroSolicitudes _filtro = const FiltroSolicitudes();
  int _pagina = 0;
  int _saltos = 0;

  FiltroSolicitudes get filtro => _filtro;
  int get pagina => _pagina;

  /// Cambia cada vez que se cambia de página (sirve para volver al inicio).
  int get saltos => _saltos;

  void cambiarFiltro(FiltroSolicitudes nuevo) {
    _filtro = nuevo;
    _pagina = 0;
    notifyListeners();
  }

  void irAPagina(int pagina) {
    _pagina = pagina;
    _saltos++;
    notifyListeners();
  }
}