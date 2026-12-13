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

/// Paleta «Ficha de referencia» de JapanImport, en versión clara y oscura.
///
/// Contraste medido (WCAG): todo el texto ≥ 4.5:1 sobre `paper` y `card` en los
/// dos modos; `control` (bordes de campos, casillas y botones) ≥ 3:1.
/// `line` y `lineStrong` son solo filetes decorativos: nunca para texto.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.paper,
    required this.surface,
    required this.card,
    required this.ink,
    required this.green,
    required this.onGreen,
    required this.greenSoft,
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

  /// Acento de marca: botones principales, selección, estado «listo».
  final Color green;
  final Color onGreen;
  final Color greenSoft;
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

  /// Avisos flotantes (snackbars): contraste invertido respecto al fondo.
  final Color inverse;
  final Color onInverse;
  final Color inverseAccent;

  static const light = AppPalette(
    paper: Color(0xFFF1F1EE),
    surface: Color(0xFFFBFBF8),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF161A17),
    green: Color(0xFF1F4D3A),
    onGreen: Color(0xFFF4F6F2),
    greenSoft: Color(0xFFDFE9E2),
    muted: Color(0xFF5F655F),
    hint: Color(0xFF686D67),
    mutedBg: Color(0xFFE9E9E3),
    line: Color(0xFFD6D6CD),
    lineStrong: Color(0xFFB9B9AD),
    control: Color(0xFF878B83),
    error: Color(0xFFA3332B),
    errorSoft: Color(0xFFF6E4E1),
    warning: Color(0xFF8A5A12),
    info: Color(0xFF35566B),
    inverse: Color(0xFF161A17),
    onInverse: Color(0xFFF4F6F2),
    inverseAccent: Color(0xFF9BD3B5),
  );

  static const dark = AppPalette(
    paper: Color(0xFF121513),
    surface: Color(0xFF181C19),
    card: Color(0xFF1E2420),
    ink: Color(0xFFE8ECE6),
    green: Color(0xFF86C9A5),
    onGreen: Color(0xFF0D1F16),
    greenSoft: Color(0xFF1C3328),
    muted: Color(0xFFA5ACA4),
    hint: Color(0xFF949B93),
    mutedBg: Color(0xFF262C28),
    line: Color(0xFF323934),
    lineStrong: Color(0xFF4F5850),
    control: Color(0xFF6B746C),
    error: Color(0xFFF2948A),
    errorSoft: Color(0xFF3B201D),
    warning: Color(0xFFE3B566),
    info: Color(0xFF93B9D1),
    inverse: Color(0xFFE8ECE6),
    onInverse: Color(0xFF161A17),
    inverseAccent: Color(0xFF1F4D3A),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      paper: l(paper, other.paper),
      surface: l(surface, other.surface),
      card: l(card, other.card),
      ink: l(ink, other.ink),
      green: l(green, other.green),
      onGreen: l(onGreen, other.onGreen),
      greenSoft: l(greenSoft, other.greenSoft),
      muted: l(muted, other.muted),
      hint: l(hint, other.hint),
      mutedBg: l(mutedBg, other.mutedBg),
      line: l(line, other.line),
      lineStrong: l(lineStrong, other.lineStrong),
      control: l(control, other.control),
      error: l(error, other.error),
      errorSoft: l(errorSoft, other.errorSoft),
      warning: l(warning, other.warning),
      info: l(info, other.info),
      inverse: l(inverse, other.inverse),
      onInverse: l(onInverse, other.onInverse),
      inverseAccent: l(inverseAccent, other.inverseAccent),
    );
  }
}

extension AppPaletteX on BuildContext {
  /// Colores del modo actual (claro u oscuro).
  AppPalette get colors => Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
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

/// Duraciones compartidas. Devuelven cero si el sistema pide reducir el movimiento.
class AppMotion {
  static const _fast = Duration(milliseconds: 120);
  static const _base = Duration(milliseconds: 200);
  static const _slow = Duration(milliseconds: 280);

  static Duration _of(BuildContext context, Duration d) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false ? Duration.zero : d;

  /// Toques y cambios de estado pequeños.
  static Duration fast(BuildContext context) => _of(context, _fast);

  /// Cambios de contenido (pasos del formulario).
  static Duration base(BuildContext context) => _of(context, _base);

  /// Barras de progreso y transiciones de bloque.
  static Duration slow(BuildContext context) => _of(context, _slow);
}

class AppText {
  /// Etiquetas: Archivo Narrow en mayúsculas con tracking. Nunca por debajo de 12.
  static TextStyle label(BuildContext context, {Color? color, double size = 12}) => GoogleFonts.archivoNarrow(
        fontSize: size < 12 ? 12 : size,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.4,
        color: color ?? context.colors.muted,
      );

  /// Folios, medidas y montos.
  static TextStyle mono(BuildContext context, {double size = 14, FontWeight weight = FontWeight.w500, Color? color}) =>
      GoogleFonts.ibmPlexMono(
        fontSize: size,
        fontWeight: weight,
        color: color ?? context.colors.ink,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle display(BuildContext context, {double size = 28, Color? color}) => _display(size, color ?? context.colors.ink);

  static TextStyle _display(double size, Color color) => GoogleFonts.archivoNarrow(
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1.05,
        letterSpacing: -0.2,
        color: color,
      );
}

ThemeData buildAppTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;
  final base = ThemeData(useMaterial3: true, brightness: brightness);
  final textTheme = GoogleFonts.archivoTextTheme(base.textTheme).apply(bodyColor: p.ink, displayColor: p.ink);
  const radius = BorderRadius.all(Radius.circular(6));

  OutlineInputBorder border(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: c, width: w));

  return base.copyWith(
    extensions: [p],
    colorScheme: ColorScheme.fromSeed(seedColor: AppPalette.light.green, brightness: brightness).copyWith(
      primary: p.green,
      onPrimary: p.onGreen,
      secondary: p.green,
      onSecondary: p.onGreen,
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
      titleTextStyle: AppText._display(22, p.ink),
    ),
    dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card,
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      labelStyle: TextStyle(color: p.muted),
      floatingLabelStyle: TextStyle(color: p.green, fontWeight: FontWeight.w600),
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
      focusedBorder: border(p.green, 2),
      errorBorder: border(p.error),
      focusedErrorBorder: border(p.error, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.green,
        foregroundColor: p.onGreen,
        disabledBackgroundColor: p.mutedBg,
        disabledForegroundColor: p.muted,
        minimumSize: const Size(64, 52),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: GoogleFonts.archivo(fontWeight: FontWeight.w600, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.ink,
        minimumSize: const Size(64, 52),
        side: BorderSide(color: p.control),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: GoogleFonts.archivo(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: p.green, textStyle: GoogleFonts.archivo(fontWeight: FontWeight.w600)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: p.card,
        foregroundColor: p.ink,
        selectedBackgroundColor: p.green,
        selectedForegroundColor: p.onGreen,
        side: BorderSide(color: p.control),
        shape: const RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.card,
      selectedColor: p.green,
      disabledColor: p.mutedBg,
      side: BorderSide(color: p.control),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(4))),
      labelStyle: GoogleFonts.archivo(fontSize: 15, color: p.ink),
      secondaryLabelStyle: GoogleFonts.archivo(fontSize: 15, color: p.onGreen, fontWeight: FontWeight.w600),
      checkmarkColor: p.onGreen,
      pressElevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    ),
    // Área táctil mínima de 48 dp en chips, casillas e íconos.
    materialTapTargetSize: MaterialTapTargetSize.padded,
    iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(minimumSize: const Size(48, 48))),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.green, linearTrackColor: p.greenSoft),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: p.green,
      foregroundColor: p.onGreen,
      shape: const RoundedRectangleBorder(borderRadius: radius),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.inverse,
      contentTextStyle: GoogleFonts.archivo(color: p.onInverse),
      actionTextColor: p.inverseAccent,
      shape: const RoundedRectangleBorder(borderRadius: radius),
    ),
    dialogTheme: DialogThemeData(backgroundColor: p.surface, surfaceTintColor: Colors.transparent),
    popupMenuTheme: PopupMenuThemeData(color: p.surface, surfaceTintColor: Colors.transparent),
    datePickerTheme: DatePickerThemeData(backgroundColor: p.surface, surfaceTintColor: Colors.transparent),
    listTileTheme: ListTileThemeData(textColor: p.ink, iconColor: p.muted),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.onGreen : p.control),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.green : p.mutedBg),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.green : p.control),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.green : Colors.transparent),
      checkColor: WidgetStatePropertyAll(p.onGreen),
      side: BorderSide(color: p.control, width: 1.5),
    ),
  );
}
