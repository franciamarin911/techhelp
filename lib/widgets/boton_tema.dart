import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:techhelp/services/controlador_tema.dart';
import 'package:techhelp/utils/movimiento.dart';

/// Interruptor de tema: sol (modo claro) y luna (modo oscuro).
/// Un toque cambia de uno al otro.
class BotonTema extends StatelessWidget {
  const BotonTema({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controladorTema,
      builder: (contexto, _) {
        final esOscuro = Theme.of(contexto).brightness == Brightness.dark;
        final duracion = Movimiento.duracion(contexto, Movimiento.normal);
        final descripcion =
            esOscuro ? 'Cambiar a modo claro' : 'Cambiar a modo oscuro';

        return Semantics(
          button: true,
          label: descripcion,
          child: Tooltip(
            message: descripcion,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                HapticFeedback.selectionClick();
                controladorTema.cambiar(
                  esOscuro ? ThemeMode.light : ThemeMode.dark,
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: AnimatedContainer(
                  duration: duracion,
                  width: 64,
                  height: 32,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      colors: esOscuro
                          ? const [Color(0xFF1E1B4B), Color(0xFF3B2F7A)]
                          : const [Color(0xFF7DD3FC), Color(0xFFFDE68A)],
                    ),
                    border: Border.all(
                      color: esOscuro
                          ? const Color(0x6667E8F9)
                          : const Color(0x80F59E0B),
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Icono del otro modo, tenue, en el lado contrario.
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Icon(
                            Icons.wb_sunny_rounded,
                            size: 15,
                            color: esOscuro
                                ? Colors.white54
                                : Colors.transparent,
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Icon(
                            Icons.nightlight_round,
                            size: 15,
                            color: esOscuro
                                ? Colors.transparent
                                : const Color(0xFF475569),
                          ),
                        ),
                      ),
                      AnimatedAlign(
                        duration: duracion,
                        curve: Curves.easeOutCubic,
                        alignment: esOscuro
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: esOscuro
                                  ? const Color(0xFFE0E7FF)
                                  : const Color(0xFFFBBF24),
                              boxShadow: [
                                BoxShadow(
                                  color: (esOscuro
                                          ? const Color(0xFF8B5CF6)
                                          : const Color(0xFFF59E0B))
                                      .withValues(alpha: 0.6),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: AnimatedSwitcher(
                              duration: duracion,
                              child: Icon(
                                esOscuro
                                    ? Icons.nightlight_round
                                    : Icons.wb_sunny_rounded,
                                key: ValueKey(esOscuro),
                                size: 16,
                                color: esOscuro
                                    ? const Color(0xFF312E81)
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}