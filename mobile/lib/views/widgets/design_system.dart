import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/icon_util.dart';

/// Clipper lingkaran bergelombang (scalloped) untuk avatar bergaya Courtside
class ScallopedCircleClipper extends CustomClipper<Path> {
  final int lobes;
  final double depthRatio;

  const ScallopedCircleClipper({
    this.lobes = 10,
    this.depthRatio = 0.08,
  });

  @override
  Path getClip(Size size) {
    final path = Path();
    final cx = size.width / 2;
    final cy = size.height / 2;
    final outerRadius = math.min(cx, cy);
    final innerRadius = outerRadius * (1 - depthRatio);
    final step = (2 * math.pi) / lobes;

    for (int i = 0; i < lobes; i++) {
      final startAngle = i * step;
      final midAngle = startAngle + step / 2;
      final endAngle = (i + 1) * step;

      final p0 = Offset(
        cx + innerRadius * math.cos(startAngle),
        cy + innerRadius * math.sin(startAngle),
      );
      final control = Offset(
        cx + (outerRadius * 1.06) * math.cos(midAngle),
        cy + (outerRadius * 1.06) * math.sin(midAngle),
      );
      final p1 = Offset(
        cx + innerRadius * math.cos(endAngle),
        cy + innerRadius * math.sin(endAngle),
      );

      if (i == 0) {
        path.moveTo(p0.dx, p0.dy);
      }
      path.quadraticBezierTo(control.dx, control.dy, p1.dx, p1.dy);
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant ScallopedCircleClipper oldClipper) {
    return oldClipper.lobes != lobes || oldClipper.depthRatio != depthRatio;
  }
}

/// Clipper persegi panjang bergelombang lembut untuk Hero Card bergaya Courtside
class ScallopedCardClipper extends CustomClipper<Path> {
  final double waveDepth;
  final double waveLength;

  const ScallopedCardClipper({
    this.waveDepth = 5.0,
    this.waveLength = 26.0,
  });

  @override
  Path getClip(Size size) {
    final path = Path();
    final w = size.width;
    final h = size.height;
    final r = 22.0;

    path.moveTo(r, waveDepth);
    // Sisi atas bergelombang
    final topCount = math.max(4, ((w - 2 * r) / waveLength).round());
    final topStep = (w - 2 * r) / topCount;
    for (int i = 0; i < topCount; i++) {
      final x0 = r + i * topStep;
      final xMid = x0 + topStep / 2;
      final x1 = x0 + topStep;
      path.quadraticBezierTo(xMid, -waveDepth * 0.4, x1, waveDepth);
    }
    path.quadraticBezierTo(w - waveDepth, waveDepth, w - waveDepth, r);

    // Sisi kanan bergelombang
    final sideCount = math.max(3, ((h - 2 * r) / waveLength).round());
    final sideStep = (h - 2 * r) / sideCount;
    for (int i = 0; i < sideCount; i++) {
      final y0 = r + i * sideStep;
      final yMid = y0 + sideStep / 2;
      final y1 = y0 + sideStep;
      path.quadraticBezierTo(w + waveDepth * 0.4, yMid, w - waveDepth, y1);
    }
    path.quadraticBezierTo(w - waveDepth, h - waveDepth, w - r, h - waveDepth);

    // Sisi bawah bergelombang
    for (int i = 0; i < topCount; i++) {
      final x0 = w - r - i * topStep;
      final xMid = x0 - topStep / 2;
      final x1 = x0 - topStep;
      path.quadraticBezierTo(xMid, h + waveDepth * 0.4, x1, h - waveDepth);
    }
    path.quadraticBezierTo(waveDepth, h - waveDepth, waveDepth, h - r);

    // Sisi kiri bergelombang
    for (int i = 0; i < sideCount; i++) {
      final y0 = h - r - i * sideStep;
      final yMid = y0 - sideStep / 2;
      final y1 = y0 - sideStep;
      path.quadraticBezierTo(-waveDepth * 0.4, yMid, waveDepth, y1);
    }
    path.quadraticBezierTo(waveDepth, waveDepth, r, waveDepth);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant ScallopedCardClipper oldClipper) {
    return oldClipper.waveDepth != waveDepth || oldClipper.waveLength != waveLength;
  }
}

/// Hiasan garis-garis tipis hijau-pink bergaya Courtside (tidak mempengaruhi layout)
class CourtsideHeaderStripes extends StatelessWidget {
  final double height;
  final BorderRadius? borderRadius;

  const CourtsideHeaderStripes({
    super.key,
    this.height = 5,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.brand(context);
    return IgnorePointer(
      child: ClipRRect(
        borderRadius: borderRadius ?? BorderRadius.zero,
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: CustomPaint(
            painter: _CourtsideStripePainter(
              primaryColor: brand.stripePrimary,
              secondaryColor: brand.stripeSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _CourtsideStripePainter extends CustomPainter {
  final Color primaryColor;
  final Color secondaryColor;

  _CourtsideStripePainter({
    required this.primaryColor,
    required this.secondaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final stripeWidth = 14.0;
    final count = (size.width / stripeWidth).ceil() + 1;
    final paint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < count; i++) {
      paint.color = i.isEven
          ? primaryColor.withValues(alpha: 0.78)
          : secondaryColor.withValues(alpha: 0.85);
      canvas.drawRect(
        Rect.fromLTWH(i * stripeWidth, 0, stripeWidth, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CourtsideStripePainter oldDelegate) {
    return oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor;
  }
}

/// Ilustrasi sederhana bunga/hati buatan sendiri untuk Empty State & Halaman Error Courtside
class CourtsideBotanicalIllustration extends StatelessWidget {
  final bool useHeart;
  final double size;

  const CourtsideBotanicalIllustration({
    super.key,
    this.useHeart = false,
    this.size = 84,
  });

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.brand(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CourtsideBotanicalPainter(
          primary: brand.primary,
          secondary: brand.secondary,
          lightPink: brand.lightPink,
          accentPink: brand.accentPink,
          useHeart: useHeart,
        ),
      ),
    );
  }
}

class _CourtsideBotanicalPainter extends CustomPainter {
  final Color primary;
  final Color secondary;
  final Color lightPink;
  final Color accentPink;
  final bool useHeart;

  _CourtsideBotanicalPainter({
    required this.primary,
    required this.secondary,
    required this.lightPink,
    required this.accentPink,
    required this.useHeart,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.44;

    // Latar lingkaran pastel pink muda
    final bgPaint = Paint()..color = lightPink.withValues(alpha: 0.45);
    canvas.drawCircle(Offset(cx, cy), r, bgPaint);

    // Garis tepi tipis hijau sage
    final borderPaint = Paint()
      ..color = secondary.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(Offset(cx, cy), r, borderPaint);

    if (useHeart) {
      final heartPaint = Paint()..color = primary;
      final w = size.width * 0.46;
      final h = size.height * 0.42;
      final topY = cy - h * 0.35;
      final path = Path()
        ..moveTo(cx, topY + h * 0.32)
        ..cubicTo(cx - w * 0.45, topY - h * 0.2, cx - w * 0.85, topY + h * 0.35, cx, topY + h)
        ..cubicTo(cx + w * 0.85, topY + h * 0.35, cx + w * 0.45, topY - h * 0.2, cx, topY + h * 0.32)
        ..close();
      canvas.drawPath(path, heartPaint);

      // Aksesoris bintang kecil pink di kanan atas
      final dotPaint = Paint()..color = accentPink;
      canvas.drawCircle(Offset(cx + r * 0.52, cy - r * 0.46), 4, dotPaint);
    } else {
      // 5 kelopak bunga bergaya Courtside
      final petalPaint = Paint()..color = primary;
      final petalDist = size.width * 0.14;
      final petalRadius = size.width * 0.125;
      for (int i = 0; i < 5; i++) {
        final angle = (i * 2 * math.pi / 5) - math.pi / 2;
        final px = cx + petalDist * math.cos(angle);
        final py = cy + petalDist * math.sin(angle);
        canvas.drawCircle(Offset(px, py), petalRadius, petalPaint);
      }
      // Putik bunga warna pink aksen
      final centerPaint = Paint()..color = accentPink;
      canvas.drawCircle(Offset(cx, cy), size.width * 0.105, centerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CourtsideBotanicalPainter oldDelegate) {
    return oldDelegate.primary != primary ||
        oldDelegate.accentPink != accentPink ||
        oldDelegate.useHeart != useHeart;
  }
}

/// Avatar pengguna yang otomatis berbentuk scalloped (bergelombang) pada tema Courtside
class AppAvatar extends StatelessWidget {
  final String initial;
  final double size;
  final double fontSize;
  final Gradient? gradient;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const AppAvatar({
    super.key,
    required this.initial,
    this.size = 36,
    this.fontSize = 14,
    this.gradient,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.brand(context);
    final bg = backgroundColor ?? brand.primary.withValues(alpha: 0.15);
    final fg = foregroundColor ?? (gradient != null ? brand.onPrimary : brand.primary);

    final inner = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: gradient == null ? bg : null,
        gradient: gradient,
        shape: brand.useScallopedShapes ? BoxShape.rectangle : BoxShape.circle,
      ),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: fontSize,
            color: fg,
          ),
        ),
      ),
    );

    if (brand.useScallopedShapes) {
      return ClipPath(
        clipper: const ScallopedCircleClipper(lobes: 10, depthRatio: 0.09),
        child: inner,
      );
    }
    return ClipOval(child: inner);
  }
}

/// Kartu standar dengan radius dinamis tema, border tipis, dan bayangan lembut
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final double? width;
  final double? height;
  final Color? color;
  final Border? border;
  final BorderRadius? borderRadius;
  final List<BoxShadow>? boxShadow;
  final Clip clipBehavior;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.onTap,
    this.width,
    this.height,
    this.color,
    this.border,
    this.borderRadius,
    this.boxShadow,
    this.clipBehavior = Clip.antiAlias,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBorderRadius = borderRadius ?? AppColors.getCardBorderRadius(context);
    final cardColor = color ?? AppColors.getCardColor(context);
    final cardBorder = border ?? Border.all(color: AppColors.getCardBorder(context), width: 1);
    final cardShadow = boxShadow ?? AppColors.getCardShadow(context);

    Widget content = Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: effectiveBorderRadius,
        border: cardBorder,
        boxShadow: cardShadow,
      ),
      child: ClipRRect(
        borderRadius: effectiveBorderRadius,
        clipBehavior: clipBehavior,
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: effectiveBorderRadius,
          child: content,
        ),
      );
    }

    return content;
  }
}

/// Kotak rounded dengan latar 12% opasitas + ikon warna penuh (Learnova style)
class PastelIconBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color? bgColor;
  final double size;
  final double iconSize;
  final double radius;

  const PastelIconBox({
    super.key,
    required this.icon,
    required this.color,
    this.bgColor,
    this.size = 44,
    this.iconSize = 22,
    this.radius = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor ?? color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Center(
        child: Icon(
          icon,
          size: iconSize,
          color: color,
        ),
      ),
    );
  }
}

/// Kartu statistik: kotak ikon pastel + angka tebal (24-28) + label + opsional tren
class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color iconColor;
  final Color? iconBgColor;
  final String? trend;
  final bool isTrendPositive;
  final VoidCallback? onTap;
  final double? width;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.iconColor,
    this.iconBgColor,
    this.trend,
    this.isTrendPositive = true,
    this.onTap,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.getTextMuted(context),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PastelIconBox(
                icon: icon,
                color: iconColor,
                bgColor: iconBgColor,
                size: 38,
                iconSize: 20,
                radius: 12,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.getTextMain(context),
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              if (trend != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: isTrendPositive
                        ? AppColors.statusResolved.withValues(alpha: 0.12)
                        : AppColors.statusRejected.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isTrendPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                        size: 13,
                        color: isTrendPositive ? AppColors.statusResolved : AppColors.statusRejected,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        trend!,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isTrendPositive ? AppColors.statusResolved : AppColors.statusRejected,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Header bagian dengan judul tegas dan tombol aksi opsional ("Lihat semua")
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? actionWidget;
  final EdgeInsetsGeometry padding;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.actionWidget,
    this.padding = const EdgeInsets.symmetric(vertical: 8),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.getTextMain(context),
                letterSpacing: -0.2,
              ),
            ),
          ),
          if (actionWidget != null)
            actionWidget!
          else if (onAction != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  actionLabel ?? 'Lihat semua',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.getPrimary(context),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Pill status kendala berlatar pastel dengan dot / icon halus
class StatusPill extends StatelessWidget {
  final String status;
  final bool showIcon;
  final double fontSize;

  const StatusPill({
    super.key,
    required this.status,
    this.showIcon = true,
    this.fontSize = 11,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final rawColor = AppColors.getStatusColor(status);
    final color = isDark
        ? (rawColor == AppColors.statusNew
            ? const Color(0xFF60A5FA)
            : (rawColor == AppColors.statusResolved ? const Color(0xFF4ADE80) : rawColor))
        : rawColor;
    final bgColor = isDark ? color.withValues(alpha: 0.18) : AppColors.getStatusBgColor(status);
    final label = IconUtil.getStatusLabel(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: isDark ? 0.35 : 0.25), width: 1),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showIcon) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: fontSize,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pill prioritas kendala berlatar pastel
class PriorityPill extends StatelessWidget {
  final String prioritas;
  final double fontSize;

  const PriorityPill({
    super.key,
    required this.prioritas,
    this.fontSize = 11,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final rawColor = AppColors.getPriorityColor(prioritas);
    final color = isDark
        ? (rawColor == AppColors.priorityLow
            ? const Color(0xFF94A3B8)
            : (rawColor == AppColors.priorityMedium ? const Color(0xFF38BDF8) : rawColor))
        : rawColor;
    final label = IconUtil.getPriorityLabel(prioritas);
    final isCritical = prioritas.toLowerCase() == 'kritis';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.2 : 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: isCritical ? FontWeight.w800 : FontWeight.w600,
                fontSize: fontSize,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Hero card ungu gradient dengan ornamen lingkaran lembut bergaya Learnova
class GradientHeroCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;
  final String? badgeText;
  final IconData? badgeIcon;
  final Widget? trailing;
  final VoidCallback? onTap;

  const GradientHeroCard({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
    this.badgeText,
    this.badgeIcon,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.brand(context);
    final heroCardRadius = BorderRadius.circular(brand.cardRadius);

    Widget innerCard = Container(
      decoration: BoxDecoration(
        gradient: brand.heroGradient,
        borderRadius: brand.useScallopedShapes ? null : heroCardRadius,
        boxShadow: [
          BoxShadow(
            color: brand.primary.withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: brand.useScallopedShapes ? BorderRadius.zero : heroCardRadius,
        child: Stack(
          children: [
            // Lingkaran dekoratif lembut
            Positioned(
              right: -20,
              top: -30,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (brand.useScallopedShapes ? brand.lightPink : Colors.white)
                      .withValues(alpha: brand.useScallopedShapes ? 0.16 : 0.1),
                ),
              ),
            ),
            Positioned(
              right: 40,
              bottom: -40,
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (brand.useScallopedShapes ? brand.accentPink : Colors.white)
                      .withValues(alpha: brand.useScallopedShapes ? 0.14 : 0.08),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(brand.useScallopedShapes ? 24 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (badgeText != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (badgeIcon != null) ...[
                            Icon(badgeIcon, size: 13, color: Colors.white),
                            const SizedBox(width: 4),
                          ],
                          Flexible(
                            child: Text(
                              badgeText!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.3,
                              ),
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                subtitle!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white.withValues(alpha: 0.85),
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      ?trailing,
                    ],
                  ),
                  if (action != null) ...[
                    const SizedBox(height: 16),
                    action!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (brand.useScallopedShapes) {
      return ClipPath(
        clipper: const ScallopedCardClipper(),
        child: innerCard,
      );
    }
    return innerCard;
  }
}

/// Widget status kosong yang bersih dan ramah
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? iconColor;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.brand(context);
    final color = iconColor ?? brand.primary;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (brand.useCourtsideIllustrations)
              const CourtsideBotanicalIllustration(useHeart: false, size: 84)
            else
              PastelIconBox(
                icon: icon,
                color: color,
                size: 72,
                iconSize: 36,
                radius: 20,
              ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.getTextMain(context),
              ),
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.getTextMuted(context),
                  height: 1.4,
                ),
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(actionLabel!),
                style: FilledButton.styleFrom(
                  backgroundColor: brand.primary,
                  foregroundColor: brand.onPrimary,
                  shape: brand.usePillButtons
                      ? const StadiumBorder()
                      : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

