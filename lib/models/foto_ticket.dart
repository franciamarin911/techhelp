import 'dart:typed_data';

/// Inserta una transformación de Cloudinary (tamaño, recorte...) en la dirección.
String urlConTransformacion(String url, String transformacion) {
  return url.replaceFirst('/image/upload/', '/image/upload/$transformacion/');
}

/// Una foto adjunta a una solicitud.
/// Corresponde a una fila de la tabla "ticket_fotos" de Supabase.
class FotoTicket {
  final String id;
  final String idDelTicket;
  final String url;
  final String idPublico;
  final DateTime creadoEn;

  const FotoTicket({
    required this.id,
    required this.idDelTicket,
    required this.url,
    required this.idPublico,
    required this.creadoEn,
  });

  factory FotoTicket.desdeMapa(Map<String, dynamic> mapa) {
    return FotoTicket(
      id: mapa['id'] as String,
      idDelTicket: mapa['ticket_id'] as String,
      url: mapa['url'] as String,
      idPublico: mapa['id_publico'] as String,
      creadoEn: DateTime.parse(mapa['creado_en'] as String).toLocal(),
    );
  }

  /// Versión liviana (400x400) para miniaturas.
  String get urlMiniatura => urlConTransformacion(url, 'c_fill,w_400,h_400,q_auto');

  /// Versión para el carrusel del detalle.
  String get urlParaCarrusel =>
      urlConTransformacion(url, 'c_fill,g_auto,w_1000,h_750,q_auto');

  /// Versión grande para el visor a pantalla completa.
  String get urlGrande => urlConTransformacion(url, 'c_limit,w_1600,q_auto');
}

/// Una imagen elegida en el teléfono, aún sin subir.
class ImagenElegida {
  final Uint8List bytes;
  final String nombre;

  const ImagenElegida({required this.bytes, required this.nombre});
}