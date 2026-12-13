import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofis_saati/models/time_slot.dart';
import 'package:ofis_saati/models/user.dart';
import 'package:ofis_saati/screens/academic/academic_home_screen.dart';
import 'package:ofis_saati/services/appointment_service.dart';
import 'package:ofis_saati/services/auth_provider.dart';
import 'package:ofis_saati/services/auth_service.dart';
import 'package:ofis_saati/services/database_service.dart';
import 'package:ofis_saati/services/password_hasher.dart';
import 'package:ofis_saati/services/time_slot_service.dart';
import 'package:ofis_saati/theme/app_theme.dart';
import 'package:provider/provider.dart';

import 'test_helpers.dart';

void main() {
  late DatabaseService db;
  late AuthService auth;
  late AuthProvider session;
  late TimeSlotService slots;
  late AppointmentService appointments;

  setUp(() {
    db = createTestDatabase();
    auth = AuthService(
        database: db, hasher: const PasswordHasher(iterations: 10));
    session = AuthProvider(authService: auth);
    slots = TimeSlotService(database: db);
    appointments = AppointmentService(database: db);
  });

  tearDown(() => db.close());

  final now = DateTime.now();
  DateTime tomorrowAt(int hour) =>
      DateTime(now.year, now.month, now.day + 1, hour);

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester
        .runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await settle(tester);
  }

  /// Öğretim üyesi olarak oturum açar.
  Future<void> signIn(WidgetTester tester) => tester.runAsync(() async {
        await session.register(
            fullName: 'Ayşe Hoca',
            email: 'hoca@uni.edu.tr',
            password: 'sifre123',
            role: UserRole.academic);
      });

  Future<TimeSlot> addSlot(WidgetTester tester, DateTime start) async {
    final slot = await tester.runAsync(() => slots.createSlot(
        currentUser: session.currentUser,
        start: start,
        end: start.add(const Duration(minutes: 30))));
    return slot!;
  }

  Future<void> openPanel(WidgetTester tester) async {
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: session),
        Provider<TimeSlotService>.value(value: slots),
        Provider<AppointmentService>.value(value: appointments),
      ],
      child: MaterialApp(
          theme: AppTheme.light, home: const AcademicHomeScreen()),
    ));
    await settle(tester);
  }

  group('Zaman Dilimleri sekmesi', () {
    testWidgets('dilim eklenir, listelenir ve silinir', (tester) async {
      await signIn(tester);
      await openPanel(tester);
      await tap(tester, find.text('Zaman Dilimleri'));
      expect(find.text('Henüz zaman dilimi eklemediniz.'), findsOneWidget);

      await tap(tester, find.byKey(const Key('add_slot_button')));
      await tester.enterText(find.byKey(const Key('slot_location')), 'B-204');
      await tap(tester, find.byKey(const Key('save_slot_button')));

      expect(find.text('10:00 - 10:30 · B-204'), findsOneWidget);
      expect(find.text('Boş'), findsOneWidget);

      await tap(tester, find.byTooltip('Sil'));
      await tap(tester, find.byKey(const Key('confirm_delete')));

      expect(find.text('Henüz zaman dilimi eklemediniz.'), findsOneWidget);
    });

    testWidgets('çakışan dilimde hata pencerede gösterilir', (tester) async {
      await signIn(tester);
      await addSlot(tester, tomorrowAt(10));
      await openPanel(tester);
      await tap(tester, find.text('Zaman Dilimleri'));

      await tap(tester, find.byKey(const Key('add_slot_button')));
      await tap(tester, find.byKey(const Key('save_slot_button')));

      expect(find.text('Bu zaman aralığı mevcut bir dilimle çakışıyor.'),
          findsOneWidget);
    });

    testWidgets('tarih seçici Türkçe açılır', (tester) async {
      await signIn(tester);
      await openPanel(tester);
      await tap(tester, find.text('Zaman Dilimleri'));
      await tap(tester, find.byKey(const Key('add_slot_button')));

      await tap(tester, find.byKey(const Key('slot_date')));

      expect(find.text('Tarih seçin'), findsOneWidget);
    });
  });
}
