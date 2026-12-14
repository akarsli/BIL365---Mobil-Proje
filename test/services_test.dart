import 'package:flutter_test/flutter_test.dart';
import 'package:ofis_saati/models/appointment.dart';
import 'package:ofis_saati/models/user.dart';
import 'package:ofis_saati/services/appointment_service.dart';
import 'package:ofis_saati/services/auth_service.dart';
import 'package:ofis_saati/services/database_service.dart';
import 'package:ofis_saati/services/exceptions.dart';
import 'package:ofis_saati/services/password_hasher.dart';
import 'package:ofis_saati/services/time_slot_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'test_helpers.dart';

void main() {
  late DatabaseService db;
  late AuthService auth;
  late TimeSlotService slots;
  late AppointmentService appointments;

  setUp(() {
    db = createTestDatabase();
    auth = AuthService(
        database: db, hasher: const PasswordHasher(iterations: 10));
    slots = TimeSlotService(database: db);
    appointments = AppointmentService(database: db);
  });

  tearDown(() => db.close());

  Future<User> student([String email = 'ogr@uni.edu.tr']) => auth.register(
      fullName: 'Ali Öğrenci',
      email: email,
      password: 'sifre123',
      role: UserRole.student);

  Future<User> academic() => auth.register(
      fullName: 'Ayşe Hoca',
      email: 'hoca@uni.edu.tr',
      password: 'sifre123',
      role: UserRole.academic);

  final tomorrow = DateTime.now().add(const Duration(days: 1));
  final start = DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 10);
  final end = start.add(const Duration(minutes: 30));

  group('AuthService', () {
    test('kayıt + giriş + oturum geri yükleme', () async {
      final u = await student();
      expect(u.id, isNotNull);
      expect(u.role, UserRole.student);

      final logged =
          await auth.login(email: 'OGR@uni.edu.tr ', password: 'sifre123');
      expect(logged.id, u.id);
      expect((await auth.restoreSession())?.id, u.id);

      await auth.logout();
      expect(await auth.restoreSession(), isNull);
    });

    test('şifre düz metin saklanmaz', () async {
      await student();
      final rows = await (await db.database).query('users');
      expect(rows.first['password_hash'], isNot('sifre123'));
      expect(rows.first['salt'], isNotEmpty);
    });

    test('yanlış şifre ve aynı e-posta reddedilir', () async {
      await student();
      expect(auth.login(email: 'ogr@uni.edu.tr', password: 'yanlis1'),
          throwsA(isA<AuthException>()));
      expect(student(), throwsA(isA<AuthException>()));
    });
  });

  group('Rol bazlı güvenlik', () {
    test('öğrenci zaman dilimi oluşturamaz (servis katmanı)', () async {
      final s = await student();
      expect(slots.createSlot(currentUser: s, start: start, end: end),
          throwsA(isA<AuthorizationException>()));
    });

    test('öğrenci zaman dilimi oluşturamaz (veritabanı tetikleyicisi)',
        () async {
      final s = await student();
      final raw = await db.database;
      expect(
        raw.insert('time_slots', {
          'academic_id': s.id,
          'start_time': start.toIso8601String(),
          'end_time': end.toIso8601String(),
          'created_at': DateTime.now().toIso8601String(),
        }),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('akademisyen randevu alamaz, öğrenci onaylayamaz', () async {
      final a = await academic();
      final s = await student();
      final slot = await slots.createSlot(currentUser: a, start: start, end: end);
      expect(appointments.book(currentUser: a, slotId: slot.id!, topic: 'x'),
          throwsA(isA<AuthorizationException>()));

      final appt = await appointments.book(
          currentUser: s, slotId: slot.id!, topic: 'Proje');
      expect(appointments.approve(currentUser: s, appointmentId: appt.id!),
          throwsA(isA<AuthorizationException>()));
    });

    test('giriş yapılmadan işlem yapılamaz', () async {
      expect(slots.getAvailableSlots(currentUser: null),
          throwsA(isA<AuthorizationException>()));
    });
  });

  group('Randevu akışı', () {
    test('aynı dilime ikinci kişi randevu alamaz; iptalden sonra alabilir',
        () async {
      final a = await academic();
      final s1 = await student('s1@uni.edu.tr');
      final s2 = await student('s2@uni.edu.tr');
      final slot = await slots.createSlot(
          currentUser: a, start: start, end: end, location: 'B-204');

      final appt = await appointments.book(
          currentUser: s1, slotId: slot.id!, topic: 'Ödev');
      expect(appt.status, AppointmentStatus.pending);
      expect(await slots.getAvailableSlots(currentUser: s2), isEmpty);
      expect(appointments.book(currentUser: s2, slotId: slot.id!, topic: 'x'),
          throwsA(isA<SlotUnavailableException>()));

      await appointments.cancel(currentUser: s1, appointmentId: appt.id!);
      final again = await appointments.book(
          currentUser: s2, slotId: slot.id!, topic: 'Sınav');
      await appointments.approve(currentUser: a, appointmentId: again.id!);

      final today =
          await appointments.getAcademicAppointmentsForDay(a, start);
      expect(today.map((x) => x.status),
          [AppointmentStatus.cancelled, AppointmentStatus.approved]);
      expect(today.last.studentName, 'Ali Öğrenci');
    });

    test('çakışan dilim ve ters zaman aralığı reddedilir', () async {
      final a = await academic();
      await slots.createSlot(currentUser: a, start: start, end: end);
      expect(
          slots.createSlot(
              currentUser: a,
              start: start.add(const Duration(minutes: 15)),
              end: end.add(const Duration(minutes: 15))),
          throwsA(isA<ValidationException>()));
      expect(slots.createSlot(currentUser: a, start: end, end: start),
          throwsA(isA<ValidationException>()));
    });
  });

  group('Zaman dilimi silme', () {
    test('boş dilim silinebilir', () async {
      final a = await academic();
      final slot = await slots.createSlot(currentUser: a, start: start, end: end);

      await slots.deleteSlot(currentUser: a, slotId: slot.id!);

      expect(await slots.getMySlots(a), isEmpty);
    });

    test('randevu alınmış dilim silinemez, öğrencinin randevusu korunur',
        () async {
      final a = await academic();
      final s = await student();
      final slot = await slots.createSlot(currentUser: a, start: start, end: end);
      await appointments.book(currentUser: s, slotId: slot.id!, topic: 'Ödev');

      expect(slots.deleteSlot(currentUser: a, slotId: slot.id!),
          throwsA(isA<ValidationException>()));
      expect(await appointments.getMyAppointments(s), hasLength(1));
    });

    test('reddedilmiş veya iptal edilmiş randevusu olan dilim silinemez',
        () async {
      final a = await academic();
      final s = await student();
      final slot = await slots.createSlot(currentUser: a, start: start, end: end);

      final rejected = await appointments.book(
          currentUser: s, slotId: slot.id!, topic: 'Ödev');
      await appointments.reject(currentUser: a, appointmentId: rejected.id!);
      await expectLater(slots.deleteSlot(currentUser: a, slotId: slot.id!),
          throwsA(isA<ValidationException>()));

      final cancelled = await appointments.book(
          currentUser: s, slotId: slot.id!, topic: 'Sınav');
      await appointments.cancel(currentUser: s, appointmentId: cancelled.id!);
      await expectLater(slots.deleteSlot(currentUser: a, slotId: slot.id!),
          throwsA(isA<ValidationException>()));

      expect(await appointments.getMyAppointments(s), hasLength(2));
      expect((await slots.getMySlots(a)).single.hasHistory, isTrue);
    });
  });
}
