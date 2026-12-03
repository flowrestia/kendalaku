import 'package:flutter/material.dart';
import 'design_system.dart';

export 'design_system.dart' show StatusPill, PriorityPill;

/// Wrapper kompatibel untuk StatusBadge yang mengarah ke StatusPill
class StatusBadge extends StatelessWidget {
  final String status;
  final bool showIcon;
  final double fontSize;

  const StatusBadge({
    super.key,
    required this.status,
    this.showIcon = true,
    this.fontSize = 11,
  });

  @override
  Widget build(BuildContext context) {
    return StatusPill(
      status: status,
      showIcon: showIcon,
      fontSize: fontSize,
    );
  }
}

/// Wrapper kompatibel untuk PriorityBadge yang mengarah ke PriorityPill
class PriorityBadge extends StatelessWidget {
  final String prioritas;
  final double fontSize;

  const PriorityBadge({
    super.key,
    required this.prioritas,
    this.fontSize = 11,
  });

  @override
  Widget build(BuildContext context) {
    return PriorityPill(
      prioritas: prioritas,
      fontSize: fontSize,
    );
  }
}
