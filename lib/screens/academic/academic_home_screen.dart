import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../widgets/role_home_scaffold.dart';

/// Akademisyen paneli. Sekmelerin içerikleri ilgili ekip üyeleri tarafından
/// doldurulacak (TimeSlotService.createSlot/deleteSlot/getMySlots,
/// AppointmentService.getPendingForAcademic/approve/reject,
/// AppointmentService.getAcademicAppointmentsForDay).
class AcademicHomeScreen extends StatelessWidget {
  const AcademicHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleHomeScaffold(
      title: 'Akademisyen Paneli',
      accentColor: AppColors.academic,
      tabs: [
        HomeTab(
          label: 'Bugün',
          icon: Icons.today_outlined,
          body: PlaceholderTab(
            title: 'Günlük Randevu Listesi',
            icon: Icons.today_outlined,
          ),
        ),
        HomeTab(
          label: 'Talepler',
          icon: Icons.pending_actions_outlined,
          body: PlaceholderTab(
            title: 'Onay Bekleyen Randevular',
            icon: Icons.pending_actions_outlined,
          ),
        ),
        HomeTab(
          label: 'Zaman Dilimleri',
          icon: Icons.schedule_outlined,
          body: PlaceholderTab(
            title: 'Ofis Saati Zaman Dilimlerim',
            icon: Icons.schedule_outlined,
          ),
        ),
      ],
    );
  }
}
