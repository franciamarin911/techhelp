import 'dart:typed_data';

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

  /// Versión liviana (400x400) para las listas: ahorra datos del teléfono.
  String get urlMiniatura => url.replaceFirst(
        '/image/upload/',
        '/image/upload/c_fill,w_400,h_400,q_auto/',
      );
}

/// Una imagen elegida en el teléfono, aún sin subir.
class ImagenElegida {
  final Uint8List bytes;
  final String nombre;

  const ImagenElegida({required this.bytes, required this.nombre});
}