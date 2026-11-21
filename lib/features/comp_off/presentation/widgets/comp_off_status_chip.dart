import 'package:flutter/material.dart';
import 'package:lms/core/theme/app_design.dart';

class CompOffStatusChip extends StatelessWidget {
  const CompOffStatusChip({
    super.key,
    required this.status,
    this.label,
  });

  final String status;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final color = _colorFor(status);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = (label ?? status).toUpperCase();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.45 : 0.35),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: isDark ? Color.lerp(color, Colors.white, 0.35) ?? color : color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Color _colorFor(String status) {
    switch (status.toLowerCase()) {
      case 'eligible':
        return AppColors.info;
      case 'pending':
        return AppColors.warning;
      case 'rejected':
        return AppColors.danger;
      case 'credited':
      case 'approved':
        return AppColors.success;
      default:
        return AppColors.muted;
    }
  }
}
