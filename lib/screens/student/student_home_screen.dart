import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../widgets/role_home_scaffold.dart';
import 'academic_list_tab.dart';
import 'my_appointments_tab.dart';

/// Öğrenci paneli.
///
/// - Boş Saatler: öğretim üyeleri → seçilen hocanın boş dilimleri →
///   konu yazarak randevu talebi (Özellik 3 ve 4)
/// - Randevularım: durumlarıyla tüm randevular ve iptal (Özellik 6)
///
/// Sekme değiştirildiğinde içerik yeniden oluşturulur, böylece yeni alınan
/// randevu "Randevularım"da hemen görünür.
class StudentHomeScreen extends StatelessWidget {
  const StudentHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleHomeScaffold(
      accentColor: AppColors.student,
      tabs: [
        HomeTab(
          label: 'Boş Saatler',
          icon: Icons.event_available_outlined,
          body: AcademicListTab(),
        ),
        HomeTab(
          label: 'Randevularım',
          icon: Icons.bookmark_border,
          body: MyAppointmentsTab(),
        ),
      ],
    );
  }
}
