import 'package:material_ui/material_ui.dart';

/// Colours come from a parking bay: asphalt, painted lines, the yellow kerb.
abstract final class Ks {
  static const asphalt = Color(0xFF14231F);
  static const slate = Color(0xFF52625C);
  static const paint = Color(0xFFF5F7F2);
  static const ground = Color(0xFFF0F3ED);
  static const line = Color(0xFFD6DDD3);
  static const kerb = Color(0xFFFFC52E);
  static const kerbSoft = Color(0xFFFFF1C7);
  static const free = Color(0xFF0E6B4C);
  static const freeSoft = Color(0xFFDDF0E4);
  static const stop = Color(0xFFB3261E);
  static const stopSoft = Color(0xFFFBE4E1);
  static const radius = 14.0;
}

ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: Ks.asphalt,
    onPrimary: Ks.paint,
    secondary: Ks.kerb,
    onSecondary: Ks.asphalt,
    secondaryContainer: Ks.kerbSoft,
    onSecondaryContainer: Ks.asphalt,
    tertiary: Ks.free,
    onTertiary: Colors.white,
    error: Ks.stop,
    onError: Colors.white,
    surface: Colors.white,
    onSurface: Ks.asphalt,
    onSurfaceVariant: Ks.slate,
    outline: Color(0xFF84918B),
    outlineVariant: Ks.line,
    surfaceTint: Colors.transparent,
  );
  const fallback = ['Mukta'];
  TextStyle s(double size, FontWeight w, [double h = 1.4, double ls = 0]) =>
      TextStyle(
        fontFamily: 'Overpass',
        fontFamilyFallback: fallback,
        fontSize: size,
        fontWeight: w,
        height: h,
        letterSpacing: ls,
        color: Ks.asphalt,
      );
  final text = TextTheme(
    displaySmall: s(34, FontWeight.w900, 1.12, -0.8),
    headlineMedium: s(26, FontWeight.w900, 1.2, -0.5),
    headlineSmall: s(22, FontWeight.w700, 1.25, -0.3),
    titleLarge: s(19, FontWeight.w700, 1.3, -0.1),
    titleMedium: s(16, FontWeight.w700, 1.35),
    titleSmall: s(14, FontWeight.w700, 1.35),
    bodyLarge: s(16, FontWeight.w400, 1.5),
    bodyMedium: s(15, FontWeight.w400, 1.5),
    bodySmall: s(13, FontWeight.w400, 1.45).copyWith(color: Ks.slate),
    labelLarge: s(16, FontWeight.w700, 1.2),
    labelMedium: s(13, FontWeight.w600, 1.2),
    labelSmall: s(12, FontWeight.w600, 1.2),
  );
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Ks.radius),
  );
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(Ks.radius),
    borderSide: BorderSide(color: c, width: w),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Overpass',
    fontFamilyFallback: fallback,
    textTheme: text,
    scaffoldBackgroundColor: Ks.ground,
    appBarTheme: AppBarTheme(
      backgroundColor: Ks.ground,
      foregroundColor: Ks.asphalt,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Ks.kerb,
        foregroundColor: Ks.asphalt,
        disabledBackgroundColor: Ks.line,
        disabledForegroundColor: Ks.slate,
        minimumSize: const Size(64, 54),
        shape: shape,
        textStyle: text.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Ks.asphalt,
        minimumSize: const Size(64, 50),
        side: const BorderSide(color: Ks.asphalt, width: 1.4),
        shape: shape,
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Ks.free,
        minimumSize: const Size(48, 48),
        textStyle: text.labelLarge,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border(const Color(0xFF84918B)),
      enabledBorder: border(const Color(0xFF84918B)),
      focusedBorder: border(Ks.asphalt, 2),
      labelStyle: text.bodyMedium!.copyWith(color: Ks.slate),
      helperMaxLines: 3,
      errorMaxLines: 3,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: Ks.asphalt,
      checkmarkColor: Ks.kerb,
      side: const BorderSide(color: Ks.line),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      labelStyle: text.labelMedium,
      secondaryLabelStyle: text.labelMedium!.copyWith(color: Ks.paint),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Ks.kerb,
      height: 68,
      labelTextStyle: WidgetStatePropertyAll(text.labelSmall),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Ks.kerb,
      selectedLabelTextStyle: text.labelMedium,
      unselectedLabelTextStyle: text.labelMedium,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Ks.ground,
      showDragHandle: true,
      constraints: BoxConstraints(maxWidth: 640),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: text.titleLarge,
      contentTextStyle: text.bodyMedium,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Ks.asphalt,
      contentTextStyle: text.bodyMedium!.copyWith(color: Ks.paint),
      shape: shape,
    ),
    dividerTheme: const DividerThemeData(color: Ks.line, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: Ks.free),
  );
}
