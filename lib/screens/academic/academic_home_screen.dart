import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../widgets/role_home_scaffold.dart';
import 'pending_requests_tab.dart';
import 'time_slots_tab.dart';
import 'today_tab.dart';

/// Akademisyen paneli.
///
/// - Bugün: seçilen günün onaylı randevuları (Özellik 7)
/// - Talepler: onay bekleyen randevular, onayla / reddet (Özellik 5)
/// - Zaman Dilimleri: ofis saati ekleme, listeleme, silme (Özellik 2)
///
/// Sekme değiştirildiğinde içerik yeniden oluşturulur, böylece yapılan
/// değişiklik diğer sekmede hemen görünür.
class AcademicHomeScreen extends StatelessWidget {
  const AcademicHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleHomeScaffold(
      accentColor: AppColors.academic,
      tabs: [
        HomeTab(
          label: 'Bugün',
          icon: Icons.today_outlined,
          body: TodayTab(),
        ),
        HomeTab(
          label: 'Talepler',
          icon: Icons.pending_actions_outlined,
          body: PendingRequestsTab(),
        ),
        HomeTab(
          label: 'Zaman Dilimleri',
          icon: Icons.schedule_outlined,
          body: TimeSlotsTab(),
        ),
      ],
    );
  }
}
