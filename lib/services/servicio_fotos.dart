import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:techhelp/models/foto_ticket.dart';
import 'package:techhelp/services/servicio_supabase.dart';

/// Error con un mensaje listo para mostrarle a la persona (en español).
class ErrorFotos implements Exception {
  final String mensaje;
  const ErrorFotos(this.mensaje);

  @override
  String toString() => mensaje;
}

/// Elegir, subir, listar y quitar las fotos de una solicitud.
///
/// La subida va directo a Cloudinary con una firma que entrega la Edge
/// Function "fotos-ticket". La clave secreta de Cloudinary nunca está en la app.
class ServicioFotos {
  ServicioFotos._();

  static const int maximoDeFotos = 3;

  /// Motivo del último fallo al subir una foto (para mostrárselo a la persona).
  static String? ultimoError;

  static const int _maximoDeBytes = 5 * 1024 * 1024;
  static const String _nombreDeLaFuncion = 'fotos-ticket';

  static const String _mensajeSinConexion =
      'No se pudo conectar. Revisa tu internet e inténtalo de nuevo.';

  static final ImagePicker _selector = ImagePicker();

  // ---------------------------------------------------------------
  // Elegir una imagen en el teléfono (ya comprimida)
  // ---------------------------------------------------------------

  /// Devuelve null si la persona cancela.
  static Future<ImagenElegida?> elegirImagen(ImageSource origen) async {
    try {
      final archivo = await _selector.pickImage(
        source: origen,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );

      if (archivo == null) return null;

      final bytes = await archivo.readAsBytes();

      if (bytes.length > _maximoDeBytes) {
        throw const ErrorFotos(
          'La foto pesa demasiado (máximo 5 MB). Elige otra más liviana.',
        );
      }

      return ImagenElegida(bytes: bytes, nombre: archivo.name);
    } on ErrorFotos {
      rethrow;
    } catch (_) {
      throw const ErrorFotos(
        'No se pudo abrir la cámara o la galería. Revisa los permisos de la app.',
      );
    }
  }

  // ---------------------------------------------------------------
  // Subir
  // ---------------------------------------------------------------

  /// Sube una foto a Cloudinary y la registra en la solicitud.
  static Future<void> subirFoto({
    required String idDelTicket,
    required ImagenElegida imagen,
  }) async {
    final firma = await _invocarFuncion({
      'accion': 'firmar_subida',
      'ticket_id': idDelTicket,
    });

    final respuestaDeCloudinary = await _subirACloudinary(firma, imagen);

    await _invocarFuncion({
      'accion': 'registrar',
      'ticket_id': idDelTicket,
      'public_id': firma['public_id'],
      'formato': respuestaDeCloudinary['format'],
    });
  }

  static Future<Map<String, dynamic>> _subirACloudinary(
    Map<String, dynamic> firma,
    ImagenElegida imagen,
  ) async {
    try {
      final direccion = Uri.parse(
        'https://api.cloudinary.com/v1_1/${firma['cloud_name']}/image/upload',
      );

      final peticion = http.MultipartRequest('POST', direccion)
        ..fields['api_key'] = '${firma['api_key']}'
        ..fields['timestamp'] = '${firma['timestamp']}'
        ..fields['signature'] = '${firma['signature']}'
        ..fields['public_id'] = '${firma['public_id']}'
        ..fields['allowed_formats'] = '${firma['allowed_formats']}'
        ..files.add(
          http.MultipartFile.fromBytes(
            'file',
            imagen.bytes,
            filename: imagen.nombre,
          ),
        );

      final enviada = await peticion.send().timeout(
        const Duration(seconds: 60),
      );
      final respuesta = await http.Response.fromStream(enviada);

      if (respuesta.statusCode != 200) {
        throw const ErrorFotos(
          'No se pudo subir la foto. Revisa que sea JPG, PNG o WEBP.',
        );
      }

      final datos = jsonDecode(respuesta.body);
      if (datos is! Map<String, dynamic> || datos['format'] == null) {
        throw const ErrorFotos('La respuesta de la subida no es válida.');
      }

      return datos;
    } on ErrorFotos {
      rethrow;
    } on TimeoutException {
      throw const ErrorFotos(
        'La subida tardó demasiado. Revisa tu conexión e inténtalo de nuevo.',
      );
    } catch (_) {
      throw const ErrorFotos(_mensajeSinConexion);
    }
  }

  // ---------------------------------------------------------------
  // Listar y quitar
  // ---------------------------------------------------------------

  static Future<List<FotoTicket>> listarFotosDelTicket(
    String idDelTicket,
  ) async {
    try {
      final filas = await ServicioSupabase.cliente
          .from('ticket_fotos')
          .select()
          .eq('ticket_id', idDelTicket)
          .order('creado_en', ascending: true);

      return filas.map((fila) => FotoTicket.desdeMapa(fila)).toList();
    } on PostgrestException {
      throw const ErrorFotos('No se pudieron cargar las fotos.');
    } catch (_) {
      throw const ErrorFotos(_mensajeSinConexion);
    }
  }

  static Future<void> eliminarFoto(String idDeLaFoto) async {
    await _invocarFuncion({'accion': 'eliminar', 'foto_id': idDeLaFoto});
  }

  // ---------------------------------------------------------------
  // Apoyo interno
  // ---------------------------------------------------------------

  static Future<Map<String, dynamic>> _invocarFuncion(
    Map<String, dynamic> cuerpo,
  ) async {
    try {
      final respuesta = await ServicioSupabase.cliente.functions.invoke(
        _nombreDeLaFuncion,
        body: cuerpo,
      );

      final datos = respuesta.data;
      if (datos is Map) return Map<String, dynamic>.from(datos);
      return {};
    } on FunctionException catch (error) {
      var mensaje = 'No se pudo completar la acción. Inténtalo de nuevo.';

      final detalles = error.details;
      if (detalles is Map && detalles['mensaje'] is String) {
        mensaje = detalles['mensaje'] as String;
        if (detalles['codigo'] is String) {
          mensaje = '$mensaje (código: ${detalles['codigo']})';
        }
      } else if (error.status == 401 || error.status == 403) {
        mensaje = 'No tienes permiso para realizar esta acción.';
      }

      throw ErrorFotos(mensaje);
    } catch (_) {
      throw const ErrorFotos(_mensajeSinConexion);
    }
  }
}
