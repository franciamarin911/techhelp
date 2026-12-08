import 'package:google_fonts/google_fonts.dart';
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

/// Estilos de texto tipo panel de control (letra monoespaciada).
class EstiloHud {
  EstiloHud._();

  static TextStyle etiqueta(Color color, {double tamano = 11}) {
    return GoogleFonts.jetBrainsMono(
      fontSize: tamano,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.3,
      color: color,
    );
  }

  static TextStyle numero(Color color, {double tamano = 32}) {
    return GoogleFonts.jetBrainsMono(
      fontSize: tamano,
      fontWeight: FontWeight.w700,
      color: color,
    );
  }
}

/// Colores propios de TECHHELP que Material no trae.
/// Las pantallas nunca escriben colores a mano, siempre los piden al tema.
@immutable
class ColoresTechhelp extends ThemeExtension<ColoresTechhelp> {
  final Color superficieTarjeta;
  final Color cristalBrillo;
  final Color borde;
  final Color textoSecundario;
  final Color superficieSuave;
  final Color acento;
  final Color acentoSecundario;
  final ParDeColores pendiente;
  final ParDeColores asignado;
  final ParDeColores enProceso;
  final ParDeColores resuelto;
  final ParDeColores cancelado;

  const ColoresTechhelp({
    required this.superficieTarjeta,
    required this.cristalBrillo,
    required this.borde,
    required this.textoSecundario,
    required this.superficieSuave,
    required this.acento,
    required this.acentoSecundario,
    required this.pendiente,
    required this.asignado,
    required this.enProceso,
    required this.resuelto,
    required this.cancelado,
  });

  /// Colores de la etiqueta según el estado de la solicitud.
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
    Color? cristalBrillo,
    Color? borde,
    Color? textoSecundario,
    Color? superficieSuave,
    Color? acento,
    Color? acentoSecundario,
    ParDeColores? pendiente,
    ParDeColores? asignado,
    ParDeColores? enProceso,
    ParDeColores? resuelto,
    ParDeColores? cancelado,
  }) {
    return ColoresTechhelp(
      superficieTarjeta: superficieTarjeta ?? this.superficieTarjeta,
      cristalBrillo: cristalBrillo ?? this.cristalBrillo,
      borde: borde ?? this.borde,
      textoSecundario: textoSecundario ?? this.textoSecundario,
      superficieSuave: superficieSuave ?? this.superficieSuave,
      acento: acento ?? this.acento,
      acentoSecundario: acentoSecundario ?? this.acentoSecundario,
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
      cristalBrillo: Color.lerp(cristalBrillo, other.cristalBrillo, t)!,
      borde: Color.lerp(borde, other.borde, t)!,
      textoSecundario: Color.lerp(textoSecundario, other.textoSecundario, t)!,
      superficieSuave: Color.lerp(superficieSuave, other.superficieSuave, t)!,
      acento: Color.lerp(acento, other.acento, t)!,
      acentoSecundario:
          Color.lerp(acentoSecundario, other.acentoSecundario, t)!,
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

/// Transición entre pantallas: la anterior se desvanece mientras la nueva
/// aparece con un leve desplazamiento hacia arriba.
class TransicionHud extends PageTransitionsBuilder {
  const TransicionHud();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(
      opacity: ReverseAnimation(secondaryAnimation),
      child: FadeTransition(
        opacity: animation.drive(CurveTween(curve: Curves.easeOut)),
        child: SlideTransition(
          position: animation.drive(
            Tween<Offset>(begin: const Offset(0, 0.02), end: Offset.zero)
                .chain(CurveTween(curve: Curves.easeOutCubic)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Temas visuales de TECHHELP: panel de control con cristal (claro y oscuro).
class TemaApp {
  TemaApp._();

  static const Color colorPrimario = Color(0xFF0E7490);

  static const ColoresTechhelp _coloresClaros = ColoresTechhelp(
    superficieTarjeta: Color(0xB3FFFFFF),
    cristalBrillo: Color(0xE6FFFFFF),
    borde: Color(0x330E7490),
    textoSecundario: Color(0xFF4A5A70),
    superficieSuave: Color(0x1F0E7490),
    acento: Color(0xFF0E7490),
    acentoSecundario: Color(0xFF6D28D9),
    pendiente: ParDeColores(Color(0x26F59E0B), Color(0xFF92400E)),
    asignado: ParDeColores(Color(0x260EA5E9), Color(0xFF075985)),
    enProceso: ParDeColores(Color(0x268B5CF6), Color(0xFF5B21B6)),
    resuelto: ParDeColores(Color(0x2610B981), Color(0xFF065F46)),
    cancelado: ParDeColores(Color(0x2664748B), Color(0xFF334155)),
  );

  static const ColoresTechhelp _coloresOscuros = ColoresTechhelp(
    superficieTarjeta: Color(0x99101C30),
    cristalBrillo: Color(0x99203556),
    borde: Color(0x4D67E8F9),
    textoSecundario: Color(0xFFA5B4CC),
    superficieSuave: Color(0x2622D3EE),
    acento: Color(0xFF22D3EE),
    acentoSecundario: Color(0xFF8B5CF6),
    pendiente: ParDeColores(Color(0x33FBBF24), Color(0xFFFCD34D)),
    asignado: ParDeColores(Color(0x3338BDF8), Color(0xFF7DD3FC)),
    enProceso: ParDeColores(Color(0x33A78BFA), Color(0xFFC4B5FD)),
    resuelto: ParDeColores(Color(0x3334D399), Color(0xFF6EE7B7)),
    cancelado: ParDeColores(Color(0x2694A3B8), Color(0xFFCBD5E1)),
  );

  static ThemeData get temaClaro => _construirTema(
        esquema: const ColorScheme(
          brightness: Brightness.light,
          primary: Color(0xFF0E7490),
          onPrimary: Color(0xFFFFFFFF),
          secondary: Color(0xFF6D28D9),
          onSecondary: Color(0xFFFFFFFF),
          error: Color(0xFFB42318),
          onError: Color(0xFFFFFFFF),
          surface: Color(0xFFEEF4FB),
          onSurface: Color(0xFF0B1220),
          onSurfaceVariant: Color(0xFF4A5A70),
          outline: Color(0xFF7A8AA3),
          outlineVariant: Color(0xFFCBD7E6),
          surfaceContainerHigh: Color(0xFFF7FAFE),
        ),
        colores: _coloresClaros,
      );

  static ThemeData get temaOscuro => _construirTema(
        esquema: const ColorScheme(
          brightness: Brightness.dark,
          primary: Color(0xFF22D3EE),
          onPrimary: Color(0xFF02131A),
          secondary: Color(0xFF8B5CF6),
          onSecondary: Color(0xFFFFFFFF),
          error: Color(0xFFFF8A80),
          onError: Color(0xFF0B0F17),
          surface: Color(0xFF08111F),
          onSurface: Color(0xFFEAF2FF),
          onSurfaceVariant: Color(0xFFA5B4CC),
          outline: Color(0xFF3B4D6B),
          outlineVariant: Color(0xFF1E2D45),
          surfaceContainerHigh: Color(0xFF0F1B2E),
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
      borderRadius: BorderRadius.circular(14),
    );
    const estiloDelTextoDeBoton = TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.3,
    );
    final panelSolido = esquema.surfaceContainerHigh;
    final formaDePanel = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: colores.borde),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      // Transparente: el fondo con rejilla lo pinta toda la app (FondoHud).
      scaffoldBackgroundColor: Colors.transparent,
      extensions: [colores],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: TransicionHud(),
          TargetPlatform.iOS: TransicionHud(),
          TargetPlatform.windows: TransicionHud(),
          TargetPlatform.linux: TransicionHud(),
          TargetPlatform.macOS: TransicionHud(),
          TargetPlatform.fuchsia: TransicionHud(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: esquema.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
          color: esquema.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: colores.superficieTarjeta,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: formaDePanel,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: panelSolido,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colores.borde),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: panelSolido,
        modalBackgroundColor: panelSolido,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          side: BorderSide(color: colores.borde),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: panelSolido,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: colores.borde),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colores.superficieTarjeta,
        indicatorColor: colores.superficieSuave,
        selectedIconTheme: IconThemeData(color: esquema.primary),
        unselectedIconTheme: IconThemeData(color: colores.textoSecundario),
        selectedLabelTextStyle: TextStyle(
          color: esquema.primary,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: colores.textoSecundario,
          fontSize: 12,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colores.superficieTarjeta,
        selectedColor: colores.superficieSuave,
        checkmarkColor: esquema.primary,
        side: BorderSide(color: colores.borde),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          color: esquema.onSurface,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(colores.superficieSuave),
        headingTextStyle: EstiloHud.etiqueta(colores.textoSecundario),
        dataTextStyle: TextStyle(color: esquema.onSurface, fontSize: 14),
        dividerThickness: 0.5,
      ),
      dividerTheme: DividerThemeData(
        color: colores.borde,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: esquema.primary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colores.superficieTarjeta,
        errorMaxLines: 3,
        hintStyle: TextStyle(color: colores.textoSecundario),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        border: _bordeDeCampo(colores.borde),
        enabledBorder: _bordeDeCampo(colores.borde),
        focusedBorder: _bordeDeCampo(esquema.primary, 1.8),
        errorBorder: _bordeDeCampo(esquema.error),
        focusedErrorBorder: _bordeDeCampo(esquema.error, 1.8),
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
        backgroundColor: panelSolido,
        contentTextStyle: TextStyle(color: esquema.onSurface),
        actionTextColor: esquema.primary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: colores.borde),
        ),
      ),
    );
  }
}