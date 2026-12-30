import 'package:flutter/material.dart';

/// Pilihan gaya warna aplikasi yang tersedia.
enum AppThemeStyle {
  indigo,
  courtside,
  neuro,
}

/// ThemeExtension untuk menyalurkan seluruh token gaya warna & bentuk
/// (Indigo maupun Courtside, mode terang maupun gelap) melalui ThemeData.
@immutable
class AppBrandTheme extends ThemeExtension<AppBrandTheme> {
  final AppThemeStyle style;
  final Color primary;
  final Color primaryLight;
  final Color onPrimary;
  final Color primaryContainer;
  final Color secondary;
  final Color accentPink;
  final Color lightPink;
  final Color background;
  final Color surface;
  final Color subtleSurface;
  final Color cardBorder;
  final Color textMain;
  final Color textMuted;
  final Color appBarBackground;
  final Color appBarForeground;
  final Color sidebarActiveBg;
  final Color sidebarActiveFg;
  final Color stripePrimary;
  final Color stripeSecondary;
  final LinearGradient heroGradient;
  final double cardRadius;
  final bool usePillButtons;
  final bool useScallopedShapes;
  final bool useScriptHeadings;
  final bool useCourtsideIllustrations;

  const AppBrandTheme({
    required this.style,
    required this.primary,
    required this.primaryLight,
    required this.onPrimary,
    required this.primaryContainer,
    required this.secondary,
    required this.accentPink,
    required this.lightPink,
    required this.background,
    required this.surface,
    required this.subtleSurface,
    required this.cardBorder,
    required this.textMain,
    required this.textMuted,
    required this.appBarBackground,
    required this.appBarForeground,
    required this.sidebarActiveBg,
    required this.sidebarActiveFg,
    required this.stripePrimary,
    required this.stripeSecondary,
    required this.heroGradient,
    required this.cardRadius,
    required this.usePillButtons,
    required this.useScallopedShapes,
    required this.useScriptHeadings,
    required this.useCourtsideIllustrations,
  });

  factory AppBrandTheme.indigo({required bool isDark}) {
    if (isDark) {
      return const AppBrandTheme(
        style: AppThemeStyle.indigo,
        primary: AppColors.primaryLight,
        primaryLight: AppColors.primaryLight,
        onPrimary: Colors.white,
        primaryContainer: Color(0x3D6C5CE7),
        secondary: AppColors.pastelPink,
        accentPink: AppColors.pastelPink,
        lightPink: AppColors.pastelPinkBg,
        background: AppColors.backgroundDark,
        surface: AppColors.surfaceDark,
        subtleSurface: Color(0xFF13172B),
        cardBorder: AppColors.cardBorderDark,
        textMain: AppColors.textMainDark,
        textMuted: AppColors.textMutedDark,
        appBarBackground: Colors.transparent,
        appBarForeground: AppColors.textMainDark,
        sidebarActiveBg: AppColors.primaryContainer,
        sidebarActiveFg: AppColors.primary,
        stripePrimary: AppColors.primary,
        stripeSecondary: AppColors.primaryLight,
        heroGradient: AppColors.heroGradient,
        cardRadius: AppColors.cardRadius,
        usePillButtons: false,
        useScallopedShapes: false,
        useScriptHeadings: false,
        useCourtsideIllustrations: false,
      );
    }
    return const AppBrandTheme(
      style: AppThemeStyle.indigo,
      primary: AppColors.primary,
      primaryLight: AppColors.primaryLight,
      onPrimary: Colors.white,
      primaryContainer: AppColors.primaryContainer,
      secondary: AppColors.pastelPink,
      accentPink: AppColors.pastelPink,
      lightPink: AppColors.pastelPinkBg,
      background: AppColors.backgroundLight,
      surface: AppColors.surfaceLight,
      subtleSurface: Color(0xFFF3F4FC),
      cardBorder: AppColors.cardBorder,
      textMain: AppColors.textMain,
      textMuted: AppColors.textMuted,
      appBarBackground: Colors.transparent,
      appBarForeground: AppColors.textMain,
      sidebarActiveBg: AppColors.primaryContainer,
      sidebarActiveFg: AppColors.primary,
      stripePrimary: AppColors.primary,
      stripeSecondary: AppColors.primaryLight,
      heroGradient: AppColors.heroGradient,
      cardRadius: AppColors.cardRadius,
      usePillButtons: false,
      useScallopedShapes: false,
      useScriptHeadings: false,
      useCourtsideIllustrations: false,
    );
  }

  factory AppBrandTheme.courtside({required bool isDark}) {
    if (isDark) {
      return const AppBrandTheme(
        style: AppThemeStyle.courtside,
        primary: Color(0xFF4FB07A),
        primaryLight: Color(0xFF74C998),
        onPrimary: Color(0xFF0F1F17),
        primaryContainer: Color(0xFF214231),
        secondary: Color(0xFF5E9A6E),
        accentPink: Color(0xFFF287B7),
        lightPink: Color(0xFFFBB6D5),
        background: Color(0xFF0F1F17),
        surface: Color(0xFF16291F),
        subtleSurface: Color(0xFF1C3327),
        cardBorder: Color(0xFF264233),
        textMain: Color(0xFFEDF4EF),
        textMuted: Color(0xFFA4BFB0),
        appBarBackground: Color(0xFF3D1F2E),
        appBarForeground: Color(0xFFEDF4EF),
        sidebarActiveBg: Color(0xFFFBB6D5),
        sidebarActiveFg: Color(0xFF12301F),
        stripePrimary: Color(0xFF4FB07A),
        stripeSecondary: Color(0xFFF287B7),
        heroGradient: LinearGradient(
          colors: [Color(0xFF124D31), Color(0xFF1E6E47)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        cardRadius: 22.0,
        usePillButtons: true,
        useScallopedShapes: true,
        useScriptHeadings: true,
        useCourtsideIllustrations: true,
      );
    }
    return const AppBrandTheme(
      style: AppThemeStyle.courtside,
      primary: Color(0xFF0E6B3F),
      primaryLight: Color(0xFF5E9A6E),
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFE3F2EA),
      secondary: Color(0xFF5E9A6E),
      accentPink: Color(0xFFF287B7),
      lightPink: Color(0xFFFBB6D5),
      background: Color(0xFFF6F4EE),
      surface: Colors.white,
      subtleSurface: Color(0xFFF1EFE7),
      cardBorder: Color(0xFFDFDDD4),
      textMain: Color(0xFF12301F),
      textMuted: Color(0xFF3E5C4A),
      appBarBackground: Color(0xFFFBB6D5),
      appBarForeground: Color(0xFF12301F),
      sidebarActiveBg: Color(0xFFFBB6D5),
      sidebarActiveFg: Color(0xFF12301F),
      stripePrimary: Color(0xFF0E6B3F),
      stripeSecondary: Color(0xFFF287B7),
      heroGradient: LinearGradient(
        colors: [Color(0xFF0E6B3F), Color(0xFF277B51)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      cardRadius: 22.0,
      usePillButtons: true,
      useScallopedShapes: true,
      useScriptHeadings: true,
      useCourtsideIllustrations: true,
    );
  }

  factory AppBrandTheme.neuro({required bool isDark}) {
    if (isDark) {
      return const AppBrandTheme(
        style: AppThemeStyle.neuro,
        primary: Color(0xFF60A5FA),
        primaryLight: Color(0xFF93C5FD),
        onPrimary: Color(0xFF0F172A),
        primaryContainer: Color(0xFF253859),
        secondary: Color(0xFF2DD4BF),
        accentPink: Color(0xFF818CF8),
        lightPink: Color(0xFF312E81),
        background: Color(0xFF1A202C),
        surface: Color(0xFF222938),
        subtleSurface: Color(0xFF293244),
        cardBorder: Color(0xFF323D52),
        textMain: Color(0xFFF1F5F9),
        textMuted: Color(0xFF94A3B8),
        appBarBackground: Color(0xFF1A202C),
        appBarForeground: Color(0xFFF1F5F9),
        sidebarActiveBg: Color(0xFF253859),
        sidebarActiveFg: Color(0xFF93C5FD),
        stripePrimary: Color(0xFF60A5FA),
        stripeSecondary: Color(0xFF2DD4BF),
        heroGradient: LinearGradient(
          colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        cardRadius: 22.0,
        usePillButtons: true,
        useScallopedShapes: false,
        useScriptHeadings: false,
        useCourtsideIllustrations: false,
      );
    }
    return const AppBrandTheme(
      style: AppThemeStyle.neuro,
      primary: Color(0xFF3B6FD8),
      primaryLight: Color(0xFF6492EB),
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFDCE7FA),
      secondary: Color(0xFF14B8A6),
      accentPink: Color(0xFF6366F1),
      lightPink: Color(0xFFE0E7FF),
      background: Color(0xFFEAEFF6),
      surface: Color(0xFFEFF3F9),
      subtleSurface: Color(0xFFE4EAF3),
      cardBorder: Color(0xFFDCE4F0),
      textMain: Color(0xFF1E293B),
      textMuted: Color(0xFF52627A),
      appBarBackground: Color(0xFFEAEFF6),
      appBarForeground: Color(0xFF1E293B),
      sidebarActiveBg: Color(0xFFDCE7FA),
      sidebarActiveFg: Color(0xFF2855B8),
      stripePrimary: Color(0xFF3B6FD8),
      stripeSecondary: Color(0xFF14B8A6),
      heroGradient: LinearGradient(
        colors: [Color(0xFF2F5EC4), Color(0xFF3B82F6)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      cardRadius: 22.0,
      usePillButtons: true,
      useScallopedShapes: false,
      useScriptHeadings: false,
      useCourtsideIllustrations: false,
    );
  }

  @override
  AppBrandTheme copyWith({
    AppThemeStyle? style,
    Color? primary,
    Color? primaryLight,
    Color? onPrimary,
    Color? primaryContainer,
    Color? secondary,
    Color? accentPink,
    Color? lightPink,
    Color? background,
    Color? surface,
    Color? subtleSurface,
    Color? cardBorder,
    Color? textMain,
    Color? textMuted,
    Color? appBarBackground,
    Color? appBarForeground,
    Color? sidebarActiveBg,
    Color? sidebarActiveFg,
    Color? stripePrimary,
    Color? stripeSecondary,
    LinearGradient? heroGradient,
    double? cardRadius,
    bool? usePillButtons,
    bool? useScallopedShapes,
    bool? useScriptHeadings,
    bool? useCourtsideIllustrations,
  }) {
    return AppBrandTheme(
      style: style ?? this.style,
      primary: primary ?? this.primary,
      primaryLight: primaryLight ?? this.primaryLight,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryContainer: primaryContainer ?? this.primaryContainer,
      secondary: secondary ?? this.secondary,
      accentPink: accentPink ?? this.accentPink,
      lightPink: lightPink ?? this.lightPink,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      subtleSurface: subtleSurface ?? this.subtleSurface,
      cardBorder: cardBorder ?? this.cardBorder,
      textMain: textMain ?? this.textMain,
      textMuted: textMuted ?? this.textMuted,
      appBarBackground: appBarBackground ?? this.appBarBackground,
      appBarForeground: appBarForeground ?? this.appBarForeground,
      sidebarActiveBg: sidebarActiveBg ?? this.sidebarActiveBg,
      sidebarActiveFg: sidebarActiveFg ?? this.sidebarActiveFg,
      stripePrimary: stripePrimary ?? this.stripePrimary,
      stripeSecondary: stripeSecondary ?? this.stripeSecondary,
      heroGradient: heroGradient ?? this.heroGradient,
      cardRadius: cardRadius ?? this.cardRadius,
      usePillButtons: usePillButtons ?? this.usePillButtons,
      useScallopedShapes: useScallopedShapes ?? this.useScallopedShapes,
      useScriptHeadings: useScriptHeadings ?? this.useScriptHeadings,
      useCourtsideIllustrations: useCourtsideIllustrations ?? this.useCourtsideIllustrations,
    );
  }

  @override
  AppBrandTheme lerp(ThemeExtension<AppBrandTheme>? other, double t) {
    if (other is! AppBrandTheme) return this;
    return AppBrandTheme(
      style: t < 0.5 ? style : other.style,
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      primaryLight: Color.lerp(primaryLight, other.primaryLight, t) ?? primaryLight,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t) ?? onPrimary,
      primaryContainer: Color.lerp(primaryContainer, other.primaryContainer, t) ?? primaryContainer,
      secondary: Color.lerp(secondary, other.secondary, t) ?? secondary,
      accentPink: Color.lerp(accentPink, other.accentPink, t) ?? accentPink,
      lightPink: Color.lerp(lightPink, other.lightPink, t) ?? lightPink,
      background: Color.lerp(background, other.background, t) ?? background,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      subtleSurface: Color.lerp(subtleSurface, other.subtleSurface, t) ?? subtleSurface,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t) ?? cardBorder,
      textMain: Color.lerp(textMain, other.textMain, t) ?? textMain,
      textMuted: Color.lerp(textMuted, other.textMuted, t) ?? textMuted,
      appBarBackground: Color.lerp(appBarBackground, other.appBarBackground, t) ?? appBarBackground,
      appBarForeground: Color.lerp(appBarForeground, other.appBarForeground, t) ?? appBarForeground,
      sidebarActiveBg: Color.lerp(sidebarActiveBg, other.sidebarActiveBg, t) ?? sidebarActiveBg,
      sidebarActiveFg: Color.lerp(sidebarActiveFg, other.sidebarActiveFg, t) ?? sidebarActiveFg,
      stripePrimary: Color.lerp(stripePrimary, other.stripePrimary, t) ?? stripePrimary,
      stripeSecondary: Color.lerp(stripeSecondary, other.stripeSecondary, t) ?? stripeSecondary,
      heroGradient: LinearGradient.lerp(heroGradient, other.heroGradient, t) ?? heroGradient,
      cardRadius: (cardRadius + (other.cardRadius - cardRadius) * t),
      usePillButtons: t < 0.5 ? usePillButtons : other.usePillButtons,
      useScallopedShapes: t < 0.5 ? useScallopedShapes : other.useScallopedShapes,
      useScriptHeadings: t < 0.5 ? useScriptHeadings : other.useScriptHeadings,
      useCourtsideIllustrations: t < 0.5 ? useCourtsideIllustrations : other.useCourtsideIllustrations,
    );
  }
}

class AppColors {
  // Brand Primary & Gradients (Learnova Indigo-Violet Theme)
  static const Color primary = Color(0xFF6C5CE7);       // Indigo-Violet
  static const Color primaryLight = Color(0xFF8E78FF);  // Soft Violet Glow
  static const Color primaryDark = Color(0xFF5B4DDB);   // Deep Violet
  static const Color primaryContainer = Color(0xFFEEECFB); // 12% pastel purple container

  // Pastel Accents for Icon Boxes (12% opacity background + full color icon)
  static const Color pastelPurple = Color(0xFF6C5CE7);
  static const Color pastelPurpleBg = Color(0x1F6C5CE7);

  static const Color pastelBlue = Color(0xFF3B82F6);
  static const Color pastelBlueBg = Color(0x1F3B82F6);

  static const Color pastelOrange = Color(0xFFF59E0B);
  static const Color pastelOrangeBg = Color(0x1FF59E0B);

  static const Color pastelGreen = Color(0xFF10B981);
  static const Color pastelGreenBg = Color(0x1F10B981);

  static const Color pastelPink = Color(0xFFEC4899);
  static const Color pastelPinkBg = Color(0x1FEC4899);

  // Legacy Accents
  static const Color accentTeal = Color(0xFF0D9488);
  static const Color accentAmber = Color(0xFFF59E0B);
  static const Color accentCyan = Color(0xFF06B6D4);
  static const Color accentOrange = pastelOrange;
  static const Color accentBlue = pastelBlue;
  static const Color accentGreen = pastelGreen;
  static const Color accentPink = pastelPink;

  // Semantic Status Colors (Warna status tetap dengan badge pil berlatar pastel)
  static const Color statusNew = Color(0xFF2563EB);        // Biru (Baru)
  static const Color statusNewBg = Color(0xFFEFF6FF);      // Pastel Biru
  
  static const Color statusProcessing = Color(0xFFEA580C); // Oranye (Sedang Diproses)
  static const Color statusProcessingBg = Color(0xFFFFF7ED); // Pastel Oranye
  
  static const Color statusWaiting = Color(0xFFD97706);    // Amber/Kuning (Menunggu Info)
  static const Color statusWaitingBg = Color(0xFFFFFBEB);  // Pastel Kuning
  
  static const Color statusResolved = Color(0xFF16A34A);   // Hijau (Selesai)
  static const Color statusResolvedBg = Color(0xFFF0FDF4); // Pastel Hijau
  
  static const Color statusRejected = Color(0xFFDC2626);   // Merah (Ditolak)
  static const Color statusRejectedBg = Color(0xFFFEF2F2); // Pastel Merah

  // Priorities
  static const Color priorityLow = Color(0xFF64748B);      // Slate Grey
  static const Color priorityMedium = Color(0xFF3B82F6);   // Royal Blue
  static const Color priorityHigh = Color(0xFFF59E0B);     // Oranye Amber
  static const Color priorityCritical = Color(0xFFE11D48); // Ruby Red

  // Surface & Neutrals (Learnova Light Palette: abu-lavender muda #F6F7FD & kartu putih)
  static const Color backgroundLight = Color(0xFFF6F7FD); // Abu-lavender muda
  static const Color backgroundGradientStart = Color(0xFFF8F9FE);
  static const Color backgroundGradientEnd = Color(0xFFF3F4FC);
  static const Color surfaceLight = Colors.white;
  static const Color cardBorder = Color(0xFFE8EAF3);      // Sangat tipis & lembut
  static const Color textMain = Color(0xFF1F2340);        // Teks utama Learnova
  static const Color textMuted = Color(0xFF6B7090);       // Teks sekunder Learnova

  // Dark Theme Tokens (Learnova Dark Palette: gelap #0F1224 & kartu #1A1D35)
  static const Color backgroundDark = Color(0xFF0F1224);
  static const Color backgroundGradientDarkStart = Color(0xFF0F1224);
  static const Color backgroundGradientDarkEnd = Color(0xFF141830);
  static const Color surfaceDark = Color(0xFF1A1D35);
  static const Color cardBorderDark = Color(0xFF282D4A);
  static const Color textMainDark = Color(0xFFF1F3F9);
  static const Color textMutedDark = Color(0xFF9DA3C4);

  // Card Geometry
  static const double cardRadius = 18.0;
  static BorderRadius get cardBorderRadius => BorderRadius.circular(cardRadius);

  static List<BoxShadow> getCardShadow(BuildContext context) {
    final dark = isDark(context);
    final currentBrand = brand(context);
    if (currentBrand.style == AppThemeStyle.neuro) {
      if (dark) {
        return [
          BoxShadow(
            color: const Color(0xFF333E54).withValues(alpha: 0.45),
            blurRadius: 10,
            offset: const Offset(-4, -4),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 14,
            offset: const Offset(6, 6),
          ),
        ];
      }
      return [
        BoxShadow(
          color: Colors.white.withValues(alpha: 0.9),
          blurRadius: 12,
          offset: const Offset(-5, -5),
        ),
        BoxShadow(
          color: const Color(0xFFB8C4D8).withValues(alpha: 0.55),
          blurRadius: 14,
          offset: const Offset(6, 6),
        ),
      ];
    }
    final shadowBase = currentBrand.textMain;
    return [
      BoxShadow(
        color: dark ? Colors.black.withValues(alpha: 0.25) : shadowBase.withValues(alpha: 0.05),
        blurRadius: 20,
        offset: const Offset(0, 4),
      ),
    ];
  }

  static List<BoxShadow> cardShadow(BuildContext context) => getCardShadow(context);

  // Gradients
  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF6C5CE7), Color(0xFF8E78FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Helper Theme Awareness
  static bool isDark(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark;
  }

  static AppBrandTheme brand(BuildContext context) {
    return Theme.of(context).extension<AppBrandTheme>() ??
        AppBrandTheme.indigo(isDark: isDark(context));
  }

  static bool isCourtside(BuildContext context) {
    return brand(context).style == AppThemeStyle.courtside;
  }

  static Color getPrimary(BuildContext context) {
    return brand(context).primary;
  }

  static Color getOnPrimary(BuildContext context) {
    return brand(context).onPrimary;
  }

  static Color getPrimaryContainer(BuildContext context) {
    return brand(context).primaryContainer;
  }

  static Color getBackgroundColor(BuildContext context) {
    return brand(context).background;
  }

  static Color getCardColor(BuildContext context) {
    return brand(context).surface;
  }

  static Color getSubtleSurfaceColor(BuildContext context) {
    return brand(context).subtleSurface;
  }

  static Color getCardBorder(BuildContext context) {
    return brand(context).cardBorder;
  }

  static Color getTextMain(BuildContext context) {
    return brand(context).textMain;
  }

  static Color getTextMuted(BuildContext context) {
    return brand(context).textMuted;
  }

  static LinearGradient getHeroGradient(BuildContext context) {
    return brand(context).heroGradient;
  }

  static double getCardRadius(BuildContext context) {
    return brand(context).cardRadius;
  }

  static BorderRadius getCardBorderRadius(BuildContext context) {
    return BorderRadius.circular(getCardRadius(context));
  }

  static List<Color> getBackgroundGradient(BuildContext context) {
    final bg = getBackgroundColor(context);
    return [bg, bg, bg];
  }

  // Helper parser Hex string ke Color
  static Color fromHex(String hexString, {Color defaultColor = primary}) {
    try {
      final buffer = StringBuffer();
      if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
      buffer.write(hexString.replaceFirst('#', ''));
      return Color(int.parse(buffer.toString(), radix: 16));
    } catch (_) {
      return defaultColor;
    }
  }

  // Helper warna status
  static Color getStatusColor(String? status) {
    if (status == null || status.trim().isEmpty) {
      return textMuted;
    }
    switch (status.trim().toLowerCase()) {
      case 'baru':
        return statusNew;
      case 'sedang_diproses':
        return statusProcessing;
      case 'menunggu_informasi':
        return statusWaiting;
      case 'selesai':
        return statusResolved;
      case 'ditolak':
        return statusRejected;
      default:
        return textMuted;
    }
  }

  static Color getStatusBgColor(String? status) {
    if (status == null || status.trim().isEmpty) {
      return cardBorder.withValues(alpha: 0.5);
    }
    switch (status.trim().toLowerCase()) {
      case 'baru':
        return statusNewBg;
      case 'sedang_diproses':
        return statusProcessingBg;
      case 'menunggu_informasi':
        return statusWaitingBg;
      case 'selesai':
        return statusResolvedBg;
      case 'ditolak':
        return statusRejectedBg;
      default:
        return cardBorder;
    }
  }

  // Helper warna prioritas
  static Color getPriorityColor(String prioritas) {
    switch (prioritas.toLowerCase()) {
      case 'rendah':
        return priorityLow;
      case 'sedang':
        return priorityMedium;
      case 'tinggi':
        return priorityHigh;
      case 'kritis':
        return priorityCritical;
      default:
        return priorityMedium;
    }
  }
}
