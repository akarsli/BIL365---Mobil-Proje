import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:ofis_saati/main.dart';
import 'package:ofis_saati/models/time_slot.dart';
import 'package:ofis_saati/models/user.dart';
import 'package:ofis_saati/services/appointment_service.dart';
import 'package:ofis_saati/services/auth_provider.dart';
import 'package:ofis_saati/services/auth_service.dart';
import 'package:ofis_saati/services/database_service.dart';
import 'package:ofis_saati/services/password_hasher.dart';
import 'package:ofis_saati/services/time_slot_service.dart';

import 'test_helpers.dart';

/// Öğrenci modülü (Özellik 3, 4, 6) ekran testleri.
void main() {
  late DatabaseService db;
  late AuthService auth;
  late TimeSlotService slots;
  late AppointmentService appointments;

  late User hoca;
  late TimeSlot slot1;
  late TimeSlot slot2;

  setUpAll(() => initializeDateFormatting('tr_TR'));

  setUp(() {
    db = createTestDatabase();
    auth = AuthService(
        database: db, hasher: const PasswordHasher(iterations: 10));
    slots = TimeSlotService(database: db);
    appointments = AppointmentService(database: db);
  });

  tearDown(() => db.close());

  /// Bir hoca ve iki boş dilim oluşturur, ardından öğrenciyi kaydeder.
  /// Öğrenci en son kaydolduğu için uygulama onun oturumuyla açılır.
  Future<User> seed(WidgetTester tester) async {
    late User student;
    await tester.runAsync(() async {
      hoca = await auth.register(
        fullName: 'Ayşe Hoca',
        email: 'hoca@uni.edu.tr',
        password: 'sifre123',
        role: UserRole.academic,
        department: 'Bilgisayar Mühendisliği',
      );
      final t = DateTime.now().add(const Duration(days: 2));
      final base = DateTime(t.year, t.month, t.day, 10);
      slot1 = await slots.createSlot(
        currentUser: hoca,
        start: base,
        end: base.add(const Duration(minutes: 20)),
        location: 'B-204',
      );
      slot2 = await slots.createSlot(
        currentUser: hoca,
        start: base.add(const Duration(minutes: 30)),
        end: base.add(const Duration(minutes: 50)),
        location: 'B-204',
      );
      student = await auth.register(
        fullName: 'Zeynep Öğrenci',
        email: 'zeynep@uni.edu.tr',
        password: 'sifre123',
        role: UserRole.student,
      );
    });
    return student;
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
  }

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(OfisSaatiApp(
      authProvider: AuthProvider(authService: auth),
      timeSlotService: slots,
      appointmentService: appointments,
    ));
    await settle(tester);
    // Liste ekranları açılışta veri çeker.
    await settle(tester);
  }

  Future<void> tapAndWait(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.tap(f);
    await settle(tester);
    await settle(tester);
  }

  Future<void> dismissSnackBar(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  testWidgets('hoca listesi → boş dilimler → randevu al → randevularım → iptal',
      (tester) async {
    final student = await seed(tester);
    await pumpApp(tester);

    // Özellik 3: hoca listesi ve boş saat sayısı
    expect(find.text('Ayşe Hoca'), findsOneWidget);
    expect(find.text('2 boş saat'), findsOneWidget);

    await tapAndWait(tester, find.byKey(Key('academic_${hoca.id}')));
    expect(find.byKey(Key('slot_${slot1.id}')), findsOneWidget);
    expect(find.byKey(Key('slot_${slot2.id}')), findsOneWidget);

    // Özellik 4: konu boşken gönderilemez
    await tapAndWait(tester, find.byKey(Key('slot_${slot1.id}')));
    await tapAndWait(tester, find.byKey(const Key('confirm_booking')));
    expect(find.text('Görüşme konusu boş bırakılamaz'), findsOneWidget);

    await tester.enterText(
        find.byKey(const Key('appointment_topic')), 'Final projesi danışma');
    await tapAndWait(tester, find.byKey(const Key('confirm_booking')));

    // Alınan dilim listeden düşer, diğeri kalır
    expect(find.byKey(Key('slot_${slot1.id}')), findsNothing);
    expect(find.byKey(Key('slot_${slot2.id}')), findsOneWidget);
    await dismissSnackBar(tester);

    // Geri dönünce boş saat sayısı güncellenir
    await tapAndWait(tester, find.byType(BackButton));
    expect(find.text('1 boş saat'), findsOneWidget);

    // Özellik 6: Randevularım
    await tapAndWait(tester, find.text('Randevularım'));
    expect(find.text('Final projesi danışma'), findsOneWidget);
    expect(find.text('Onay Bekliyor'), findsOneWidget);

    final apptId = (await tester.runAsync(
            () => appointments.getMyAppointments(student)))
        ?.first
        .id;
    expect(apptId, isNotNull);

    await tapAndWait(tester, find.byKey(Key('cancel_$apptId')));
    await tapAndWait(tester, find.byKey(const Key('confirm_cancel')));
    expect(find.text('İptal Edildi'), findsOneWidget);
    expect(find.byKey(Key('cancel_$apptId')), findsNothing);
    await dismissSnackBar(tester);

    // İptal edilen dilim tekrar boşa çıkar
    await tapAndWait(tester, find.text('Boş Saatler'));
    expect(find.text('2 boş saat'), findsOneWidget);
  });

  testWidgets('form açıkken başka öğrenci dilimi alırsa randevu reddedilir',
      (tester) async {
    await seed(tester);
    await pumpApp(tester);

    await tapAndWait(tester, find.byKey(Key('academic_${hoca.id}')));
    await tapAndWait(tester, find.byKey(Key('slot_${slot1.id}')));

    // Başka bir öğrenci aynı dilimi bu arada alıyor
    await tester.runAsync(() async {
      final other = await auth.register(
        fullName: 'Ali Öğrenci',
        email: 'ali@uni.edu.tr',
        password: 'sifre123',
        role: UserRole.student,
      );
      await appointments.book(
          currentUser: other, slotId: slot1.id!, topic: 'Ödev sorusu');
    });

    await tester.enterText(
        find.byKey(const Key('appointment_topic')), 'Final projesi danışma');
    await tapAndWait(tester, find.byKey(const Key('confirm_booking')));

    expect(find.text('Bu zaman dilimi başka bir öğrenci tarafından alındı.'),
        findsOneWidget);
    expect(find.byKey(Key('slot_${slot1.id}')), findsNothing);
    expect(find.byKey(Key('slot_${slot2.id}')), findsOneWidget);
  });
}
