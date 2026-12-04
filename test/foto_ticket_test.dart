import 'package:flutter_test/flutter_test.dart';
import 'package:techhelp/models/foto_ticket.dart';

void main() {
  group('FotoTicket', () {
    final foto = FotoTicket(
      id: '1',
      idDelTicket: '2',
      url: 'https://res.cloudinary.com/demo/image/upload/techhelp/tickets/2/abc.jpg',
      idPublico: 'techhelp/tickets/2/abc',
      creadoEn: DateTime(2026, 12, 1),
    );

    test('la miniatura agrega la transformación y conserva la ruta', () {
      expect(
        foto.urlMiniatura,
        'https://res.cloudinary.com/demo/image/upload/'
        'c_fill,w_400,h_400,q_auto/techhelp/tickets/2/abc.jpg',
      );
    });

    test('la dirección original no cambia', () {
      expect(foto.url.contains('c_fill'), isFalse);
    });
  });
}