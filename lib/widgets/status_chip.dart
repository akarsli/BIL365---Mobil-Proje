import 'package:flutter/material.dart';

import '../models/appointment.dart';
import '../theme/app_colors.dart';

/// Randevu durumunu renkli bir etiketle gösterir.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final AppointmentStatus status;

  Color get _color => switch (status) {
        AppointmentStatus.pending => AppColors.warning,
        AppointmentStatus.approved => AppColors.success,
        AppointmentStatus.rejected => AppColors.error,
        AppointmentStatus.cancelled => AppColors.textSecondary,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: _color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
