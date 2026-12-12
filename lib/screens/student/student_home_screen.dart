import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../widgets/role_home_scaffold.dart';

/// Öğrenci paneli. Sekmelerin içerikleri ilgili ekip üyeleri tarafından
/// doldurulacak (TimeSlotService.getAvailableSlots, AppointmentService.book,
/// AppointmentService.getMyAppointments, AppointmentService.cancel).
class StudentHomeScreen extends StatelessWidget {
  const StudentHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleHomeScaffold(
      title: 'Öğrenci Paneli',
      accentColor: AppColors.student,
      tabs: [
        HomeTab(
          label: 'Boş Saatler',
          icon: Icons.event_available_outlined,
          body: PlaceholderTab(
            title: 'Boş Zaman Dilimleri',
            icon: Icons.event_available_outlined,
          ),
        ),
        HomeTab(
          label: 'Randevularım',
          icon: Icons.bookmark_border,
          body: PlaceholderTab(
            title: 'Randevularım',
            icon: Icons.bookmark_border,
          ),
        ),
      ],
    );
  }
}
