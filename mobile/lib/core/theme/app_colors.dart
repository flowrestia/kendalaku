import 'package:flutter/material.dart';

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
    return [
      BoxShadow(
        color: dark ? Colors.black.withValues(alpha: 0.25) : const Color(0x0D1F2340), // 5% opacity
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

  static Color getBackgroundColor(BuildContext context) {
    return isDark(context) ? backgroundDark : backgroundLight;
  }

  static Color getCardColor(BuildContext context) {
    return isDark(context) ? surfaceDark : surfaceLight;
  }

  static Color getCardBorder(BuildContext context) {
    return isDark(context) ? cardBorderDark : cardBorder;
  }

  static Color getTextMain(BuildContext context) {
    return isDark(context) ? textMainDark : textMain;
  }

  static Color getTextMuted(BuildContext context) {
    return isDark(context) ? textMutedDark : textMuted;
  }

  static List<Color> getBackgroundGradient(BuildContext context) {
    if (isDark(context)) {
      return [
        backgroundGradientDarkStart,
        backgroundDark,
        backgroundGradientDarkEnd,
      ];
    }
    return [
      backgroundGradientStart,
      backgroundLight,
      backgroundGradientEnd,
    ];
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
