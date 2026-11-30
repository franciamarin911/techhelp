import 'package:material_ui/material_ui.dart';
import 'package:techhelp/utils/constantes_app.dart';

/// Un par de colores: el de fondo y el del texto de una etiqueta.
@immutable
class ParDeColores {
  final Color fondo;
  final Color texto;

  const ParDeColores(this.fondo, this.texto);

  static ParDeColores lerp(ParDeColores a, ParDeColores b, double t) {
    return ParDeColores(
      Color.lerp(a.fondo, b.fondo, t)!,
      Color.lerp(a.texto, b.texto, t)!,
    );
  }
}

/// Colores propios de TECHHELP que Material no trae (estados, bordes...).
/// Hay una versión clara y una oscura; las pantallas nunca escriben colores
/// a mano, siempre los piden al tema.
@immutable
class ColoresTechhelp extends ThemeExtension<ColoresTechhelp> {
  final Color superficieTarjeta;
  final Color borde;
  final Color textoSecundario;
  final Color superficieSuave;
  final ParDeColores pendiente;
  final ParDeColores asignado;
  final ParDeColores enProceso;
  final ParDeColores resuelto;
  final ParDeColores cancelado;

  const ColoresTechhelp({
    required this.superficieTarjeta,
    required this.borde,
    required this.textoSecundario,
    required this.superficieSuave,
    required this.pendiente,
    required this.asignado,
    required this.enProceso,
    required this.resuelto,
    required this.cancelado,
  });

  /// Colores de la etiqueta según el estado de la solicitud.
  /// Cualquier estado desconocido (por ejemplo "cancelado") usa el gris.
  ParDeColores paraEstado(String estado) {
    switch (estado) {
      case EstadosTicket.pendiente:
        return pendiente;
      case EstadosTicket.asignado:
        return asignado;
      case EstadosTicket.enProceso:
        return enProceso;
      case EstadosTicket.resuelto:
        return resuelto;
      default:
        return cancelado;
    }
  }

  @override
  ColoresTechhelp copyWith({
    Color? superficieTarjeta,
    Color? borde,
    Color? textoSecundario,
    Color? superficieSuave,
    ParDeColores? pendiente,
    ParDeColores? asignado,
    ParDeColores? enProceso,
    ParDeColores? resuelto,
    ParDeColores? cancelado,
  }) {
    return ColoresTechhelp(
      superficieTarjeta: superficieTarjeta ?? this.superficieTarjeta,
      borde: borde ?? this.borde,
      textoSecundario: textoSecundario ?? this.textoSecundario,
      superficieSuave: superficieSuave ?? this.superficieSuave,
      pendiente: pendiente ?? this.pendiente,
      asignado: asignado ?? this.asignado,
      enProceso: enProceso ?? this.enProceso,
      resuelto: resuelto ?? this.resuelto,
      cancelado: cancelado ?? this.cancelado,
    );
  }

  @override
  ColoresTechhelp lerp(ThemeExtension<ColoresTechhelp>? other, double t) {
    if (other is! ColoresTechhelp) return this;

    return ColoresTechhelp(
      superficieTarjeta:
          Color.lerp(superficieTarjeta, other.superficieTarjeta, t)!,
      borde: Color.lerp(borde, other.borde, t)!,
      textoSecundario: Color.lerp(textoSecundario, other.textoSecundario, t)!,
      superficieSuave: Color.lerp(superficieSuave, other.superficieSuave, t)!,
      pendiente: ParDeColores.lerp(pendiente, other.pendiente, t),
      asignado: ParDeColores.lerp(asignado, other.asignado, t),
      enProceso: ParDeColores.lerp(enProceso, other.enProceso, t),
      resuelto: ParDeColores.lerp(resuelto, other.resuelto, t),
      cancelado: ParDeColores.lerp(cancelado, other.cancelado, t),
    );
  }
}

/// Atajo: context.coloresTechhelp
extension ColoresDeContexto on BuildContext {
  ColoresTechhelp get coloresTechhelp =>
      Theme.of(this).extension<ColoresTechhelp>()!;
}

/// Temas visuales de TECHHELP (Material 3): claro y oscuro.
class TemaApp {
  TemaApp._();

  static const Color colorPrimario = Color(0xFF4338CA);

  static const ColoresTechhelp _coloresClaros = ColoresTechhelp(
    superficieTarjeta: Color(0xFFFFFFFF),
    borde: Color(0xFFE4E7EC),
    textoSecundario: Color(0xFF5B6475),
    superficieSuave: Color(0xFFEEF0FF),
    pendiente: ParDeColores(Color(0xFFFFF4D6), Color(0xFF8A5A00)),
    asignado: ParDeColores(Color(0xFFE0E7FF), Color(0xFF3730A3)),
    enProceso: ParDeColores(Color(0xFFF1E4FF), Color(0xFF6B21A8)),
    resuelto: ParDeColores(Color(0xFFDCF5E6), Color(0xFF166534)),
    cancelado: ParDeColores(Color(0xFFECEEF2), Color(0xFF475467)),
  );

  static const ColoresTechhelp _coloresOscuros = ColoresTechhelp(
    superficieTarjeta: Color(0xFF151B26),
    borde: Color(0xFF263041),
    textoSecundario: Color(0xFFA3ADBD),
    superficieSuave: Color(0xFF1B2340),
    pendiente: ParDeColores(Color(0xFF3A2E10), Color(0xFFFBD36B)),
    asignado: ParDeColores(Color(0xFF1E2A5C), Color(0xFFB7C3FF)),
    enProceso: ParDeColores(Color(0xFF321C4D), Color(0xFFDDB8FF)),
    resuelto: ParDeColores(Color(0xFF123424), Color(0xFF8FE0B0)),
    cancelado: ParDeColores(Color(0xFF232A36), Color(0xFFB6BECB)),
  );

  static ThemeData get temaClaro => _construirTema(
        esquema: const ColorScheme(
          brightness: Brightness.light,
          primary: Color(0xFF4338CA),
          onPrimary: Color(0xFFFFFFFF),
          secondary: Color(0xFF4338CA),
          onSecondary: Color(0xFFFFFFFF),
          error: Color(0xFFB42318),
          onError: Color(0xFFFFFFFF),
          surface: Color(0xFFF7F8FA),
          onSurface: Color(0xFF101828),
          onSurfaceVariant: Color(0xFF5B6475),
          outline: Color(0xFF98A2B3),
          outlineVariant: Color(0xFFE4E7EC),
          surfaceContainerHigh: Color(0xFFFFFFFF),
        ),
        colores: _coloresClaros,
      );

  static ThemeData get temaOscuro => _construirTema(
        esquema: const ColorScheme(
          brightness: Brightness.dark,
          primary: Color(0xFF9AA8FF),
          onPrimary: Color(0xFF0B0F17),
          secondary: Color(0xFF9AA8FF),
          onSecondary: Color(0xFF0B0F17),
          error: Color(0xFFFF8A80),
          onError: Color(0xFF0B0F17),
          surface: Color(0xFF0B0F17),
          onSurface: Color(0xFFF2F4F7),
          onSurfaceVariant: Color(0xFFA3ADBD),
          outline: Color(0xFF4B5568),
          outlineVariant: Color(0xFF263041),
          surfaceContainerHigh: Color(0xFF151B26),
        ),
        colores: _coloresOscuros,
      );

  static OutlineInputBorder _bordeDeCampo(Color color, [double ancho = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: ancho),
    );
  }

  static ThemeData _construirTema({
    required ColorScheme esquema,
    required ColoresTechhelp colores,
  }) {
    final formaDeBoton = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    const estiloDelTextoDeBoton = TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      scaffoldBackgroundColor: esquema.surface,
      extensions: [colores],
      appBarTheme: AppBarTheme(
        backgroundColor: esquema.surface,
        foregroundColor: esquema.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: esquema.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: colores.superficieTarjeta,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colores.borde),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colores.superficieTarjeta,
        errorMaxLines: 3,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        border: _bordeDeCampo(esquema.outline),
        enabledBorder: _bordeDeCampo(esquema.outline),
        focusedBorder: _bordeDeCampo(esquema.primary, 2),
        errorBorder: _bordeDeCampo(esquema.error),
        focusedErrorBorder: _bordeDeCampo(esquema.error, 2),
        disabledBorder: _bordeDeCampo(colores.borde),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: formaDeBoton,
          textStyle: estiloDelTextoDeBoton,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: formaDeBoton,
          side: BorderSide(color: colores.borde, width: 1.5),
          textStyle: estiloDelTextoDeBoton,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}