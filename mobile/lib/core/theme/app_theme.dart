import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get lightTheme =>
      getTheme(style: AppThemeStyle.indigo, brightness: Brightness.light);

  static ThemeData get darkTheme =>
      getTheme(style: AppThemeStyle.indigo, brightness: Brightness.dark);

  static ThemeData get courtsideLightTheme =>
      getTheme(style: AppThemeStyle.courtside, brightness: Brightness.light);

  static ThemeData get courtsideDarkTheme =>
      getTheme(style: AppThemeStyle.courtside, brightness: Brightness.dark);

  static ThemeData getTheme({
    required AppThemeStyle style,
    required Brightness brightness,
  }) {
    final isDark = brightness == Brightness.dark;
    final brand = switch (style) {
      AppThemeStyle.courtside => AppBrandTheme.courtside(isDark: isDark),
      AppThemeStyle.neuro => AppBrandTheme.neuro(isDark: isDark),
      AppThemeStyle.indigo => AppBrandTheme.indigo(isDark: isDark),
    };

    final baseTextTheme = isDark
        ? GoogleFonts.plusJakartaSansTextTheme(ThemeData.dark().textTheme)
        : GoogleFonts.plusJakartaSansTextTheme();

    final OutlinedBorder buttonShape = brand.usePillButtons
        ? const StadiumBorder()
        : RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      primaryColor: brand.primary,
      scaffoldBackgroundColor: brand.background,
      extensions: [brand],
      colorScheme: ColorScheme.fromSeed(
        brightness: brightness,
        seedColor: brand.primary,
        primary: brand.primary,
        onPrimary: brand.onPrimary,
        primaryContainer: brand.primaryContainer,
        onPrimaryContainer: brand.textMain,
        secondary: brand.secondary,
        tertiary: AppColors.pastelOrange,
        surface: brand.surface,
        onSurface: brand.textMain,
        error: AppColors.statusRejected,
      ),
      textTheme: baseTextTheme.copyWith(
        displayLarge: baseTextTheme.displayLarge?.copyWith(
          fontSize: 26,
          fontWeight: FontWeight.bold,
          color: brand.textMain,
          letterSpacing: -0.5,
        ),
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: brand.textMain,
          letterSpacing: -0.4,
        ),
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: brand.textMain,
          letterSpacing: -0.2,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: brand.textMain,
        ),
        titleSmall: baseTextTheme.titleSmall?.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: brand.textMuted,
        ),
        bodyLarge: baseTextTheme.bodyLarge?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: brand.textMain,
        ),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          fontSize: 13,
          color: brand.textMain,
        ),
        bodySmall: baseTextTheme.bodySmall?.copyWith(
          fontSize: 12,
          color: brand.textMuted,
        ),
        labelLarge: baseTextTheme.labelLarge?.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        labelSmall: baseTextTheme.labelSmall?.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: brand.textMuted,
        ),
      ),
      cardTheme: CardThemeData(
        color: brand.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(brand.cardRadius),
          side: BorderSide(color: brand.cardBorder, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: brand.appBarBackground,
        foregroundColor: brand.appBarForeground,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: brand.appBarForeground,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(color: brand.appBarForeground),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: brand.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(brand.usePillButtons ? 18 : 14),
          borderSide: BorderSide(color: brand.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(brand.usePillButtons ? 18 : 14),
          borderSide: BorderSide(color: brand.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(brand.usePillButtons ? 18 : 14),
          borderSide: BorderSide(color: brand.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(brand.usePillButtons ? 18 : 14),
          borderSide: const BorderSide(color: AppColors.statusRejected),
        ),
        hintStyle: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          color: brand.textMuted,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: brand.primary,
          foregroundColor: brand.onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: buttonShape,
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brand.primary,
          foregroundColor: brand.onPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: buttonShape,
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: brand.primary,
          side: BorderSide(color: brand.cardBorder),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: buttonShape,
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: brand.primary,
          shape: buttonShape,
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: brand.primary,
        foregroundColor: brand.onPrimary,
        shape: brand.usePillButtons
            ? const StadiumBorder()
            : RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      segmentedButtonTheme: brand.usePillButtons
          ? SegmentedButtonThemeData(
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return brand.sidebarActiveBg;
                  }
                  return brand.surface;
                }),
                foregroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return brand.sidebarActiveFg;
                  }
                  return brand.textMain;
                }),
                side: WidgetStatePropertyAll(BorderSide(color: brand.cardBorder)),
              ),
            )
          : null,
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: brand.surface,
        modalBackgroundColor: brand.surface,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: brand.surface,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: brand.textMain,
        ),
      ),
    );
  }

  /// Tipografi script (Dancing Script) HANYA untuk logo "KendalaKu" dan salam di Beranda
  /// saat gaya tema Courtside aktif. Pada gaya Indigo tetap menggunakan Plus Jakarta Sans.
  static TextStyle brandScriptStyle(
    BuildContext context, {
    required double fontSize,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double? letterSpacing,
  }) {
    final brand = AppColors.brand(context);
    final effectiveColor = color ?? brand.textMain;
    if (brand.useScriptHeadings) {
      return GoogleFonts.dancingScript(
        fontSize: fontSize + 4,
        fontWeight: fontWeight,
        color: effectiveColor,
      );
    }
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: effectiveColor,
      letterSpacing: letterSpacing,
    );
  }
}
