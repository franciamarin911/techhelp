import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:techhelp/models/foto_ticket.dart';
import 'package:techhelp/services/servicio_supabase.dart';

/// Foto principal de una solicitud y cuántas fotos tiene.
class PortadaTicket {
  final String urlDePortada;
  final int cantidad;

  const PortadaTicket({required this.urlDePortada, required this.cantidad});
}

/// Guarda las portadas ya consultadas y las pide a Supabase en un solo grupo,
/// para no hacer una consulta por tarjeta.
class CachePortadas {
  CachePortadas._();

  static final Map<String, PortadaTicket?> _datos = {};
  static final Set<String> _pendientes = {};
  static final Set<String> _enCamino = {};
  static Timer? _temporizador;
  static int _generacion = 0;

  /// Cambia cada vez que llegan datos nuevos (las tarjetas lo escuchan).
  static final ValueNotifier<int> cambios = ValueNotifier<int>(0);

  static PortadaTicket? de(String idDelTicket) => _datos[idDelTicket];

  /// Pide la portada de una solicitud (no hace nada si ya la tiene).
  static void pedir(String idDelTicket) {
    if (_datos.containsKey(idDelTicket) || _enCamino.contains(idDelTicket)) {
      return;
    }
    _pendientes.add(idDelTicket);
    _temporizador ??= Timer(
      const Duration(milliseconds: 40),
      _cargarPendientes,
    );
  }

  /// Olvida todo: se usa cuando cambian las fotos de alguna solicitud.
  static void invalidar() {
    _generacion++;
    _datos.clear();
    _pendientes.clear();
    cambios.value++;
  }

  static Future<void> _cargarPendientes() async {
    _temporizador = null;
    final ids = _pendientes.toList();
    _pendientes.clear();
    if (ids.isEmpty) return;

    _enCamino.addAll(ids);
    final generacion = _generacion;
    final resultado = <String, PortadaTicket?>{for (final id in ids) id: null};
    var salioBien = true;

    try {
      final filas = await ServicioSupabase.cliente
          .from('ticket_fotos')
          .select('ticket_id, url, creado_en')
          .inFilter('ticket_id', ids)
          .order('creado_en', ascending: true);

      final cantidades = <String, int>{};
      final primeras = <String, String>{};

      for (final fila in filas) {
        final id = fila['ticket_id'] as String;
        cantidades[id] = (cantidades[id] ?? 0) + 1;
        primeras.putIfAbsent(id, () => fila['url'] as String);
      }

      for (final id in ids) {
        final url = primeras[id];
        if (url != null) {
          resultado[id] = PortadaTicket(
            urlDePortada: urlConTransformacion(
              url,
              'c_fill,g_auto,w_720,h_400,q_auto',
            ),
            cantidad: cantidades[id] ?? 1,
          );
        }
      }
    } catch (_) {
      salioBien = false;
    }

    _enCamino.removeAll(ids);

    if (generacion != _generacion) {
      // Mientras cargaba cambiaron las fotos: se descarta y se vuelve a pedir.
      cambios.value++;
      return;
    }

    if (salioBien) {
      _datos.addAll(resultado);
      cambios.value++;
    }
  }
}