import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:techhelp/models/categoria.dart';
import 'package:techhelp/services/catalogo_categorias.dart';
import 'package:techhelp/services/servicio_supabase.dart';

/// Error con un mensaje listo para mostrarle a la persona (en español).
class ErrorCategorias implements Exception {
  final String mensaje;
  const ErrorCategorias(this.mensaje);

  @override
  String toString() => mensaje;
}

/// Administración de categorías (solo el administrador puede escribir;
/// la seguridad la hace cumplir la base de datos).
class ServicioCategorias {
  ServicioCategorias._();

  static const String _mensajeSinConexion =
      'No se pudo conectar. Revisa tu internet e inténtalo de nuevo.';

  /// Convierte un nombre en una clave segura: "Redes y Telefonía" ->
  /// "redes_y_telefonia". Devuelve texto vacío si no se puede formar una.
  static String generarClave(String nombre) {
    const conTildes = 'áàäâéèëêíìïîóòöôúùüûñ';
    const sinTildes = 'aaaaeeeeiiiioooouuuun';

    var clave = nombre.trim().toLowerCase();
    for (var posicion = 0; posicion < conTildes.length; posicion++) {
      clave = clave.replaceAll(conTildes[posicion], sinTildes[posicion]);
    }

    clave = clave
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');

    if (clave.isEmpty) return '';
    if (!RegExp(r'^[a-z]').hasMatch(clave)) clave = 'c_$clave';
    if (clave.length > 30) {
      clave = clave.substring(0, 30).replaceAll(RegExp(r'_+$'), '');
    }
    return clave;
  }

  static Future<List<Categoria>> listar() async {
    try {
      final filas = await ServicioSupabase.cliente
          .from('categorias')
          .select()
          .order('nombre', ascending: true);

      return filas.map((fila) => Categoria.desdeMapa(fila)).toList();
    } on PostgrestException {
      throw const ErrorCategorias('No se pudieron cargar las categorías.');
    } catch (_) {
      throw const ErrorCategorias(_mensajeSinConexion);
    }
  }

  static Future<void> crear(String nombre) async {
    final clave = generarClave(nombre);
    if (clave.length < 2) {
      throw const ErrorCategorias('Ese nombre no es válido.');
    }

    await _ejecutar(
      () => ServicioSupabase.cliente
          .from('categorias')
          .insert({'clave': clave, 'nombre': nombre.trim()}),
    );
  }

  static Future<void> renombrar({
    required String clave,
    required String nombreNuevo,
  }) async {
    await _ejecutar(
      () => ServicioSupabase.cliente
          .from('categorias')
          .update({'nombre': nombreNuevo.trim()}).eq('clave', clave),
    );
  }

  static Future<void> cambiarActiva({
    required String clave,
    required bool activa,
  }) async {
    await _ejecutar(
      () => ServicioSupabase.cliente
          .from('categorias')
          .update({'activa': activa}).eq('clave', clave),
    );
  }

  static Future<void> _ejecutar(Future<dynamic> Function() accion) async {
    try {
      await accion();
      await CatalogoCategorias.cargar();
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw const ErrorCategorias(
          'Ya existe una categoría con ese nombre.',
        );
      }
      if (error.code == '42501') {
        throw const ErrorCategorias('No tienes permiso para hacer esto.');
      }
      if (error.code == '23514') {
        throw const ErrorCategorias('El nombre no cumple las reglas.');
      }
      throw const ErrorCategorias(
        'No se pudo guardar el cambio. Inténtalo de nuevo.',
      );
    } catch (_) {
      throw const ErrorCategorias(_mensajeSinConexion);
    }
  }
}