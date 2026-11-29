import 'package:flutter_test/flutter_test.dart';
import 'package:techhelp/utils/constantes_app.dart';
import 'package:techhelp/utils/textos_ticket.dart';
import 'package:techhelp/utils/validaciones.dart';

void main() {
  group('Validaciones de inicio de sesión', () {
    test('rechaza un correo vacío o con solo espacios', () {
      expect(Validaciones.validarCorreo(null), isNotNull);
      expect(Validaciones.validarCorreo(''), isNotNull);
      expect(Validaciones.validarCorreo('   '), isNotNull);
    });

    test('rechaza correos con formato inválido', () {
      expect(Validaciones.validarCorreo('ana'), isNotNull);
      expect(Validaciones.validarCorreo('ana@'), isNotNull);
      expect(Validaciones.validarCorreo('ana@ejemplo'), isNotNull);
      expect(Validaciones.validarCorreo('ana @ejemplo.com'), isNotNull);
    });

    test('acepta un correo válido, incluso con espacios alrededor', () {
      expect(Validaciones.validarCorreo('ana@ejemplo.com'), isNull);
      expect(Validaciones.validarCorreo('  ana@ejemplo.com  '), isNull);
    });

    test('rechaza una contraseña vacía y acepta una escrita', () {
      expect(Validaciones.validarContrasena(null), isNotNull);
      expect(Validaciones.validarContrasena(''), isNotNull);
      expect(Validaciones.validarContrasena('abc12345'), isNull);
    });
  });

  group('Validaciones de la nueva solicitud', () {
    test('título: límites de 5 a 80 caracteres', () {
      expect(Validaciones.validarTitulo(null), isNotNull);
      expect(Validaciones.validarTitulo('     '), isNotNull);
      expect(Validaciones.validarTitulo('a' * 4), isNotNull);
      expect(Validaciones.validarTitulo('a' * 5), isNull);
      expect(Validaciones.validarTitulo('a' * 80), isNull);
      expect(Validaciones.validarTitulo('a' * 81), isNotNull);
    });

    test('título: los espacios de los bordes no cuentan', () {
      expect(Validaciones.validarTitulo('  abcd  '), isNotNull);
      expect(Validaciones.validarTitulo('  abcde  '), isNull);
    });

    test('descripción: límites de 10 a 500 caracteres', () {
      expect(Validaciones.validarDescripcion(null), isNotNull);
      expect(Validaciones.validarDescripcion('a' * 9), isNotNull);
      expect(Validaciones.validarDescripcion('a' * 10), isNull);
      expect(Validaciones.validarDescripcion('a' * 500), isNull);
      expect(Validaciones.validarDescripcion('a' * 501), isNotNull);
    });

    test('ubicación: límites de 3 a 80 caracteres', () {
      expect(Validaciones.validarUbicacion(null), isNotNull);
      expect(Validaciones.validarUbicacion('a' * 2), isNotNull);
      expect(Validaciones.validarUbicacion('a' * 3), isNull);
      expect(Validaciones.validarUbicacion('a' * 80), isNull);
      expect(Validaciones.validarUbicacion('a' * 81), isNotNull);
    });

    test('listas desplegables: exigen una opción elegida', () {
      expect(Validaciones.validarOpcionElegida(null), isNotNull);
      expect(Validaciones.validarOpcionElegida(''), isNotNull);
      expect(Validaciones.validarOpcionElegida('alta'), isNull);
    });
        test('cuenta los emojis igual que la base de datos', () {
      // "😀" vale 1 código Unicode (aunque ocupe 2 piezas internas de Dart).
      expect(Validaciones.contarCaracteres('😀'), 1);
      expect(Validaciones.validarDescripcion('😀' * 500), isNull);
      expect(Validaciones.validarDescripcion('😀' * 501), isNotNull);
    });

    test('las tildes y la eñe cuentan como un solo carácter', () {
      expect(Validaciones.contarCaracteres('ñandú'), 5);
      expect(Validaciones.validarTitulo('ñandú'), isNull);
    });
  });

  group('Flujo de estados de la solicitud', () {
    test('asignado avanza a en proceso', () {
      expect(
        TextosTicket.estadoSiguiente(EstadosTicket.asignado),
        EstadosTicket.enProceso,
      );
    });

    test('en proceso avanza a resuelto', () {
      expect(
        TextosTicket.estadoSiguiente(EstadosTicket.enProceso),
        EstadosTicket.resuelto,
      );
    });

    test('pendiente y resuelto no tienen botón de avance', () {
      expect(TextosTicket.estadoSiguiente(EstadosTicket.pendiente), isNull);
      expect(TextosTicket.estadoSiguiente(EstadosTicket.resuelto), isNull);
    });

    test('los textos visibles cubren todos los estados', () {
      expect(TextosTicket.estado(EstadosTicket.enProceso), 'En proceso');
      expect(TextosTicket.estado(EstadosTicket.resuelto), 'Resuelto');
    });
  });
}