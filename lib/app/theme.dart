import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colores fijos del «papel»: el recuadro de firma y la vista del PDF son
/// blancos en los dos modos, porque las firmas son tinta oscura sobre papel.
class PaperColors {
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF161A17);
  static const line = Color(0xFFD6D6CD);
  static const hint = Color(0xFF686D67);
}

/// Paleta de JapanImport: negro y dorado, estilo relojería de lujo. La app
/// usa solo modo oscuro.
///
/// Contraste medido (WCAG, test/palette_contrast_test.dart): todo el texto
/// ≥ 4.5:1 sobre `paper` y `card`; `control` (bordes de campos y botones)
/// ≥ 3:1. `line` y `lineStrong` son solo filetes decorativos: nunca para texto.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.paper,
    required this.surface,
    required this.card,
    required this.ink,
    required this.gold,
    required this.goldBright,
    required this.onGold,
    required this.goldSoft,
    required this.muted,
    required this.hint,
    required this.mutedBg,
    required this.line,
    required this.lineStrong,
    required this.control,
    required this.error,
    required this.errorSoft,
    required this.warning,
    required this.info,
    required this.success,
    required this.violet,
    required this.inverse,
    required this.onInverse,
    required this.inverseAccent,
  });

  /// Fondo de las pantallas.
  final Color paper;
  final Color surface;

  /// Campos y tarjetas.
  final Color card;

  /// Texto principal.
  final Color ink;

  /// Acento de marca: botones principales, selección, cifras destacadas.
  final Color gold;

  /// Extremo claro del degradado dorado de los botones.
  final Color goldBright;
  final Color onGold;
  final Color goldSoft;
  final Color muted;
  final Color hint;
  final Color mutedBg;
  final Color line;
  final Color lineStrong;
  final Color control;
  final Color error;
  final Color errorSoft;
  final Color warning;
  final Color info;

  /// Estados «lista» y «entregado».
  final Color success;

  /// Estado «en camino».
  final Color violet;

  /// Avisos flotantes (snackbars): contraste invertido respecto al fondo.
  final Color inverse;
  final Color onInverse;
  final Color inverseAccent;

  static const dark = AppPalette(
    paper: Color(0xFF0A0A0B),
    surface: Color(0xFF111113),
    card: Color(0xFF17171A),
    ink: Color(0xFFF4EFE6),
    gold: Color(0xFFD4AF6A),
    goldBright: Color(0xFFEBD3A0),
    onGold: Color(0xFF15110A),
    goldSoft: Color(0xFF2B2417),
    muted: Color(0xFFA9A398),
    hint: Color(0xFF959086),
    mutedBg: Color(0xFF222226),
    line: Color(0xFF29292E),
    lineStrong: Color(0xFF3E3E45),
    control: Color(0xFF706B64),
    error: Color(0xFFF2958B),
    errorSoft: Color(0xFF3A1F1C),
    warning: Color(0xFFF0A55E),
    info: Color(0xFF8FB9EA),
    success: Color(0xFF86CFA0),
    violet: Color(0xFFBBA6F2),
    inverse: Color(0xFFF4EFE6),
    onInverse: Color(0xFF141414),
    inverseAccent: Color(0xFF7A5718),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) => t < 0.5 ? this : (other ?? this);
}

extension AppPaletteX on BuildContext {
  /// Colores de la app.
  AppPalette get colors => Theme.of(this).extension<AppPalette>() ?? AppPalette.dark;
}

/// Ritmo de espaciado 4/8 dp.
class AppSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;

  /// Separación entre campos de un formulario.
  static const field = 16.0;

  /// Separación entre secciones.
  static const section = 32.0;
}

/// Radios: más grandes cuanto mayor es la superficie.
class AppRadius {
  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 20.0;
  static const xl = 26.0;
}

/// Profundidad: en fondo negro la sombra casi no se ve, así que la tarjeta
/// se separa con un borde tenue y una sombra profunda muy suave.
class AppDepth {
  static List<BoxShadow> soft(BuildContext context) => const [
    BoxShadow(color: Color(0x66000000), blurRadius: 24, spreadRadius: -8, offset: Offset(0, 12)),
  ];

  static Border? edge(BuildContext context) => Border.all(color: context.colors.line);

  /// Decoración de tarjeta estándar.
  static BoxDecoration card(BuildContext context, {Color? color, double radius = AppRadius.lg}) => BoxDecoration(
    color: color ?? context.colors.card,
    borderRadius: BorderRadius.circular(radius),
    boxShadow: soft(context),
    border: edge(context),
  );

  /// Tarjeta destacada: borde dorado fino y un brillo cálido arriba.
  static BoxDecoration feature(BuildContext context, {double radius = AppRadius.lg}) {
    final c = context.colors;
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: c.gold.withValues(alpha: 0.45)),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color.alphaBlend(c.gold.withValues(alpha: 0.16), c.card), c.card],
      ),
      boxShadow: soft(context),
    );
  }
}

/// Degradado dorado de los botones principales y del logotipo.
class AppGradients {
  static LinearGradient gold(BuildContext context) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [context.colors.goldBright, context.colors.gold, const Color(0xFFB08A45)],
    stops: const [0, 0.55, 1],
  );
}

/// Duraciones compartidas. Devuelven cero si el sistema pide reducir el movimiento.
class AppMotion {
  static const _fast = Duration(milliseconds: 120);
  static const _base = Duration(milliseconds: 200);
  static const _slow = Duration(milliseconds: 280);

  static Duration _of(BuildContext context, Duration d) => MediaQuery.maybeDisableAnimationsOf(context) ?? false ? Duration.zero : d;

  /// Toques y cambios de estado pequeños.
  static Duration fast(BuildContext context) => _of(context, _fast);

  /// Cambios de contenido (pasos del formulario).
  static Duration base(BuildContext context) => _of(context, _base);

  /// Barras de progreso y transiciones de bloque.
  static Duration slow(BuildContext context) => _of(context, _slow);
}

class AppText {
  /// Etiquetas pequeñas: seminegrita, sin mayúsculas forzadas. Nunca por debajo de 12.
  static TextStyle label(BuildContext context, {Color? color, double size = 13}) => GoogleFonts.plusJakartaSans(
    fontSize: size < 12 ? 12 : size,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    color: color ?? context.colors.muted,
  );

  /// Folios, medidas y montos: cifras de ancho fijo para que alineen.
  static TextStyle mono(BuildContext context, {double size = 14, FontWeight weight = FontWeight.w600, Color? color}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: weight,
        letterSpacing: 0.2,
        color: color ?? context.colors.ink,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle display(BuildContext context, {double size = 28, Color? color}) => _display(size, color ?? context.colors.ink);

  /// Títulos grandes en serif (Playfair Display), como en una etiqueta de relojería.
  static TextStyle serif(BuildContext context, {double size = 30, Color? color, FontWeight weight = FontWeight.w600}) =>
      GoogleFonts.playfairDisplay(fontSize: size, fontWeight: weight, height: 1.15, color: color ?? context.colors.ink);

  /// Marca en versalitas espaciadas («JAPANIMPORT»).
  static TextStyle brand(BuildContext context, {double size = 13, Color? color}) => GoogleFonts.plusJakartaSans(
    fontSize: size,
    fontWeight: FontWeight.w700,
    letterSpacing: size * 0.32,
    color: color ?? context.colors.gold,
  );

  static TextStyle _display(double size, Color color) => GoogleFonts.plusJakartaSans(
    fontSize: size,
    fontWeight: FontWeight.w800,
    height: 1.12,
    letterSpacing: size >= 24 ? -0.6 : -0.3,
    color: color,
  );
}

ThemeData buildAppTheme() {
  const p = AppPalette.dark;
  const brightness = Brightness.dark;
  final base = ThemeData(useMaterial3: true, brightness: brightness);
  final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(bodyColor: p.ink, displayColor: p.ink);
  const radius = BorderRadius.all(Radius.circular(AppRadius.md));

  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: radius,
    borderSide: BorderSide(color: c, width: w),
  );

  return base.copyWith(
    extensions: [p],
    colorScheme: ColorScheme.fromSeed(seedColor: p.gold, brightness: brightness).copyWith(
      primary: p.gold,
      onPrimary: p.onGold,
      secondary: p.gold,
      onSecondary: p.onGold,
      surface: p.surface,
      onSurface: p.ink,
      onSurfaceVariant: p.muted,
      error: p.error,
      outline: p.control,
      outlineVariant: p.line,
      surfaceContainerHighest: p.mutedBg,
      surfaceContainerHigh: p.card,
      surfaceContainer: p.card,
      inverseSurface: p.inverse,
      onInverseSurface: p.onInverse,
    ),
    scaffoldBackgroundColor: p.paper,
    canvasColor: p.paper,
    textTheme: textTheme,
    iconTheme: IconThemeData(color: p.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: p.paper,
      surfaceTintColor: Colors.transparent,
      foregroundColor: p.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      titleTextStyle: AppText._display(20, p.ink),
    ),
    dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card,
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: TextStyle(color: p.muted),
      floatingLabelStyle: TextStyle(color: p.gold, fontWeight: FontWeight.w600),
      hintStyle: TextStyle(color: p.hint),
      helperStyle: TextStyle(color: p.muted, fontSize: 13),
      errorStyle: TextStyle(color: p.error, fontSize: 13, fontWeight: FontWeight.w500),
      prefixStyle: TextStyle(color: p.muted),
      suffixStyle: TextStyle(color: p.muted),
      prefixIconColor: p.muted,
      suffixIconColor: p.muted,
      errorMaxLines: 2,
      helperMaxLines: 2,
      border: border(p.control),
      enabledBorder: border(p.control),
      focusedBorder: border(p.gold, 2),
      errorBorder: border(p.error),
      focusedErrorBorder: border(p.error, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.gold,
        foregroundColor: p.onGold,
        disabledBackgroundColor: p.mutedBg,
        disabledForegroundColor: p.muted,
        minimumSize: const Size(64, 54),
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.ink,
        minimumSize: const Size(64, 54),
        backgroundColor: p.card,
        side: BorderSide(color: p.control),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.gold,
        textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: p.card,
        foregroundColor: p.ink,
        selectedBackgroundColor: p.gold,
        selectedForegroundColor: p.onGold,
        side: BorderSide(color: p.control),
        shape: const RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.card,
      selectedColor: p.gold,
      disabledColor: p.mutedBg,
      side: BorderSide(color: p.control),
      shape: const StadiumBorder(),
      labelStyle: GoogleFonts.plusJakartaSans(fontSize: 15, color: p.ink),
      secondaryLabelStyle: GoogleFonts.plusJakartaSans(fontSize: 15, color: p.onGold, fontWeight: FontWeight.w600),
      checkmarkColor: p.onGold,
      pressElevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    ),
    // Área táctil mínima de 48 dp en chips, casillas e íconos.
    materialTapTargetSize: MaterialTapTargetSize.padded,
    iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(minimumSize: const Size(48, 48))),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.gold, linearTrackColor: p.goldSoft),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: p.gold,
      foregroundColor: p.onGold,
      elevation: 2,
      highlightElevation: 4,
      extendedTextStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 16),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.inverse,
      contentTextStyle: GoogleFonts.plusJakartaSans(color: p.onInverse),
      actionTextColor: p.inverseAccent,
      shape: const RoundedRectangleBorder(borderRadius: radius),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.xl))),
      titleTextStyle: AppText._display(20, p.ink),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
    ),
    cardTheme: CardThemeData(
      color: p.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg))),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: radius),
    ),
    datePickerTheme: DatePickerThemeData(backgroundColor: p.surface, surfaceTintColor: Colors.transparent),
    listTileTheme: ListTileThemeData(textColor: p.ink, iconColor: p.muted),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: p.goldSoft,
      height: 68,
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => GoogleFonts.plusJakartaSans(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? p.gold : p.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? p.gold : p.muted)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.onGold : p.control),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.gold : p.mutedBg),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.gold : p.control),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.gold : Colors.transparent),
      checkColor: WidgetStatePropertyAll(p.onGold),
      side: BorderSide(color: p.control, width: 1.5),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(5))),
    ),
  );
}
