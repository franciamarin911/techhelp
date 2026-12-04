import 'package:flutter_test/flutter_test.dart';
import 'package:techhelp/models/ticket.dart';
import 'package:techhelp/services/servicio_categorias.dart';

Ticket _ticketAceptadoA(DateTime momento) {
  return Ticket(
    id: '1',
    titulo: 'Titulo de prueba',
    descripcion: 'Descripcion de prueba',
    categoria: 'otro',
    prioridad: 'media',
    ubicacion: 'Aula 1',
    estado: 'asignado',
    creadoPor: 'a',
    asignadoA: 'b',
    creadoEn: momento,
    actualizadoEn: momento,
    aceptadoEn: momento,
  );
}

void main() {
  group('Plazo para liberar una solicitud', () {
    const plazo = Duration(minutes: 30);
    final aceptada = DateTime(2026, 12, 1, 10, 0);

    test('queda tiempo dentro del plazo', () {
      final restante = _ticketAceptadoA(aceptada).tiempoRestanteParaLiberar(
        plazo: plazo,
        ahora: DateTime(2026, 12, 1, 10, 10),
      );
      expect(restante, const Duration(minutes: 20));
    });

    test('no queda tiempo cuando el plazo terminó', () {
      expect(
        _ticketAceptadoA(aceptada).tiempoRestanteParaLiberar(
          plazo: plazo,
          ahora: DateTime(2026, 12, 1, 10, 30),
        ),
        isNull,
      );
      expect(
        _ticketAceptadoA(aceptada).tiempoRestanteParaLiberar(
          plazo: plazo,
          ahora: DateTime(2026, 12, 1, 11, 0),
        ),
        isNull,
      );
    });

    test('sin fecha de aceptación no hay plazo', () {
      final sinAceptar = Ticket(
        id: '1',
        titulo: 't',
        descripcion: 'd',
        categoria: 'otro',
        prioridad: 'media',
        ubicacion: 'u',
        estado: 'asignado',
        creadoPor: 'a',
        asignadoA: 'b',
        creadoEn: aceptada,
        actualizadoEn: aceptada,
      );
      expect(sinAceptar.tiempoRestanteParaLiberar(plazo: plazo), isNull);
    });
  });

  group('Clave de una categoría', () {
    test('quita tildes, espacios y mayúsculas', () {
      expect(
        ServicioCategorias.generarClave('Redes y Telefonía'),
        'redes_y_telefonia',
      );
      expect(ServicioCategorias.generarClave('  Año 2026 '), 'ano_2026');
    });

    test('si empieza con número, agrega un prefijo', () {
      expect(ServicioCategorias.generarClave('123 Aulas'), 'c_123_aulas');
    });

    test('un nombre sin letras ni números no genera clave', () {
      expect(ServicioCategorias.generarClave('!!!'), '');
    });

    test('la clave no pasa de 30 caracteres', () {
      final clave = ServicioCategorias.generarClave('a' * 50);
      expect(clave.length <= 30, isTrue);
    });
  });
}