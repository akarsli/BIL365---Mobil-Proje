import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofis_saati/models/appointment.dart';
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

  /// Yeni bir öğrenci açar ve dilime onun adına randevu alır.
  Future<Appointment> bookSlot(
      WidgetTester tester, TimeSlot slot, String name, String topic) async {
    final appointment = await tester.runAsync(() async {
      final student = await auth.register(
          fullName: name,
          email: 's${slot.id}@uni.edu.tr',
          password: 'sifre123',
          role: UserRole.student);
      return appointments.book(
          currentUser: student, slotId: slot.id!, topic: topic);
    });
    return appointment!;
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

  group('Talepler sekmesi', () {
    testWidgets('talep konusuyla listelenir ve onaylanır', (tester) async {
      await signIn(tester);
      final slot = await addSlot(tester, tomorrowAt(10));
      final appt =
          await bookSlot(tester, slot, 'Ali Öğrenci', 'Bitirme projesi');
      await openPanel(tester);
      await tap(tester, find.text('Talepler'));

      expect(find.text('Ali Öğrenci'), findsOneWidget);
      expect(find.text('Bitirme projesi'), findsOneWidget);

      await tap(tester, find.byKey(Key('approve_${appt.id}')));

      expect(find.text('Onay bekleyen randevu talebi yok.'), findsOneWidget);
      final day = await tester.runAsync(() => appointments
          .getAcademicAppointmentsForDay(session.currentUser, slot.startTime));
      expect(day!.single.status, AppointmentStatus.approved);
    });

    testWidgets('reddedilince dilim tekrar boşa çıkar', (tester) async {
      await signIn(tester);
      final slot = await addSlot(tester, tomorrowAt(10));
      final appt = await bookSlot(tester, slot, 'Ali Öğrenci', 'Ödev');
      await openPanel(tester);
      await tap(tester, find.text('Talepler'));

      await tap(tester, find.byKey(Key('reject_${appt.id}')));
      await tap(tester, find.byKey(const Key('confirm_reject')));

      expect(find.text('Onay bekleyen randevu talebi yok.'), findsOneWidget);
      final free = await tester.runAsync(() =>
          slots.getAvailableSlots(currentUser: session.currentUser));
      expect(free!.map((s) => s.id), [slot.id]);

      await tap(tester, find.text('Zaman Dilimleri'));
      expect(find.text('Boş'), findsOneWidget);
      // Öğrencinin geçmişi korunsun diye silme düğmesi çıkmaz.
      expect(find.byTooltip('Sil'), findsNothing);
      expect(find.textContaining('randevu geçmişi var'), findsOneWidget);
    });
  });

  group('Bugün sekmesi', () {
    testWidgets('yalnızca onaylı randevular, saat sırasıyla', (tester) async {
      await signIn(tester);
      final late = await addSlot(tester, tomorrowAt(14));
      final early = await addSlot(tester, tomorrowAt(9));
      final waiting = await addSlot(tester, tomorrowAt(11));
      final lateAppt = await bookSlot(tester, late, 'Geç Gelen', 'Sınav');
      final earlyAppt = await bookSlot(tester, early, 'Erken Gelen', 'Ödev');
      await bookSlot(tester, waiting, 'Bekleyen Öğrenci', 'Staj');
      await tester.runAsync(() async {
        for (final appt in [lateAppt, earlyAppt]) {
          await appointments.approve(
              currentUser: session.currentUser, appointmentId: appt.id!);
        }
      });
      await openPanel(tester);

      // Randevular yarın; bugünün ajandası boş.
      expect(find.text('Bu gün için onaylanmış randevu yok.'), findsOneWidget);

      await tap(tester, find.byKey(const Key('next_day')));

      expect(find.text('Bekleyen Öğrenci'), findsNothing);
      expect(tester.getTopLeft(find.text('Erken Gelen')).dy,
          lessThan(tester.getTopLeft(find.text('Geç Gelen')).dy));

      await tap(tester, find.byKey(const Key('previous_day')));
      expect(find.text('Erken Gelen'), findsNothing);
    });
  });
}
