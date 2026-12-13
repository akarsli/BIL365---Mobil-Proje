import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'screens/auth_gate.dart';
import 'services/appointment_service.dart';
import 'services/auth_provider.dart';
import 'services/time_slot_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR');
  runApp(const OfisSaatiApp());
}

class OfisSaatiApp extends StatelessWidget {
  const OfisSaatiApp({
    super.key,
    this.authProvider,
    this.timeSlotService,
    this.appointmentService,
  });

  /// Testlerde sahte sağlayıcı / test veritabanlı servis verebilmek için.
  final AuthProvider? authProvider;
  final TimeSlotService? timeSlotService;
  final AppointmentService? appointmentService;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => (authProvider ?? AuthProvider())..init(),
        ),
        Provider<TimeSlotService>(
            create: (_) => timeSlotService ?? TimeSlotService()),
        Provider<AppointmentService>(
            create: (_) => appointmentService ?? AppointmentService()),
      ],
      child: MaterialApp(
        title: 'OfisSaati',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const AuthGate(),
      ),
    );
  }
}
