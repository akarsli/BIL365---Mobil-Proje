import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ofis_saati/models/appointment.dart';
import 'package:ofis_saati/models/user.dart';
import 'package:ofis_saati/services/appointment_service.dart';
import 'package:ofis_saati/services/auth_service.dart';
import 'package:ofis_saati/services/database_service.dart';
import 'package:ofis_saati/services/exceptions.dart';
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
    auth = createTestAuth(db);
    slots = TimeSlotService(database: db);
    appointments = AppointmentService(database: db);
  });

  tearDown(() => db.close());

  Future<User> student([String email = 'ogr@uni.edu.tr']) => auth.register(
      fullName: 'Ali Öğrenci', email: email, password: 'sifre123');

  Future<User> admin() => auth.login(
      email: DatabaseService.adminEmail,
      password: DatabaseService.adminDefaultPassword);

  Future<User> academic() async => auth.createAcademic(
      currentUser: await admin(),
      fullName: 'Ayşe Hoca',
      email: 'hoca@uni.edu.tr',
      password: 'sifre123');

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

  group('Yönetici', () {
    test('veritabanı tek bir yönetici hesabıyla başlar', () async {
      final a = await admin();
      expect(a.role, UserRole.admin);
      final rows = await (await db.database)
          .query('users', where: 'role = ?', whereArgs: ['admin']);
      expect(rows, hasLength(1));
    });

    test('herkese açık kayıt yalnızca öğrenci açar', () async {
      final u = await student();
      expect(u.role, UserRole.student);
    });

    test('öğretim üyesini yalnızca yönetici ekleyebilir', () async {
      final s = await student();
      final a = await academic();
      expect(a.role, UserRole.academic);
      for (final user in [s, a, null]) {
        expect(
          auth.createAcademic(
              currentUser: user,
              fullName: 'Yetkisiz Hoca',
              email: 'x${user?.id}@uni.edu.tr',
              password: 'sifre123'),
          throwsA(isA<AuthorizationException>()),
        );
      }
      // Yöneticinin oturumu, eklenen öğretim üyesine geçmez.
      expect((await auth.restoreSession())?.role, UserRole.admin);
    });

    test('ikinci yönetici veritabanında engellenir', () async {
      final raw = await db.database;
      expect(
        raw.insert('users', {
          'full_name': 'İkinci Yönetici',
          'email': 'admin2@ofissaati.com',
          'password_hash': 'x',
          'salt': 'y',
          'role': 'admin',
          'created_at': DateTime.now().toIso8601String(),
        }),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('yönetici öğretim üyesi işlemlerini yapamaz', () async {
      final a = await admin();
      expect(slots.createSlot(currentUser: a, start: start, end: end),
          throwsA(isA<AuthorizationException>()));
    });
  });

  test('sürüm 1 veritabanı veriler korunarak sürüm 2\'ye geçer', () async {
    final dir = await Directory.systemTemp.createTemp('ofis_saati_test');
    final path = '${dir.path}/v1.db';
    final factory = databaseFactoryFfiNoIsolate;
    final v1 = await factory.openDatabase(path,
        options: OpenDatabaseOptions(
          version: 1,
          onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
          onCreate: (d, _) async {
            await d.execute('''CREATE TABLE users (
              id INTEGER PRIMARY KEY AUTOINCREMENT, full_name TEXT NOT NULL,
              email TEXT NOT NULL UNIQUE COLLATE NOCASE,
              password_hash TEXT NOT NULL, salt TEXT NOT NULL,
              role TEXT NOT NULL CHECK (role IN ('student', 'academic')),
              department TEXT, created_at TEXT NOT NULL)''');
            await d.execute('''CREATE TABLE appointments (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              slot_id INTEGER NOT NULL REFERENCES time_slots(id) ON DELETE CASCADE,
              student_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
              topic TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'pending',
              created_at TEXT NOT NULL, updated_at TEXT)''');
            await d.execute('''CREATE TABLE time_slots (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              academic_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
              start_time TEXT NOT NULL, end_time TEXT NOT NULL, location TEXT,
              created_at TEXT NOT NULL, CHECK (end_time > start_time))''');
            await d.execute('''CREATE TRIGGER trg_slot_owner_must_be_academic
              BEFORE INSERT ON time_slots
              WHEN (SELECT role FROM users WHERE id = NEW.academic_id) IS NOT 'academic'
              BEGIN SELECT RAISE(ABORT, 'x'); END''');
          },
        ));
    final now = DateTime.now().toIso8601String();
    final hocaId = await v1.insert('users', {
      'full_name': 'Eski Hoca', 'email': 'eski@uni.edu.tr',
      'password_hash': 'h', 'salt': 's', 'role': 'academic', 'created_at': now,
    });
    await v1.insert('time_slots', {
      'academic_id': hocaId, 'start_time': start.toIso8601String(),
      'end_time': end.toIso8601String(), 'created_at': now,
    });
    await v1.close();

    final upgraded = DatabaseService(
        factory: factory, databasePath: path, hasher: testHasher);
    final d = await upgraded.database;
    final users = await d.query('users', orderBy: 'id');
    expect(users.map((u) => u['role']), ['academic', 'admin']);
    expect(users.first['id'], hocaId);
    // users yeniden kurulurken zaman dilimi silinmemeli (CASCADE).
    expect(await d.query('time_slots'), hasLength(1));
    // Tetikleyiciler geçişten sonra da çalışıyor.
    final adminId = users.last['id'];
    expect(
      d.insert('time_slots', {
        'academic_id': adminId, 'start_time': start.toIso8601String(),
        'end_time': end.toIso8601String(), 'created_at': now,
      }),
      throwsA(isA<DatabaseException>()),
    );
    expect((await d.rawQuery('PRAGMA foreign_keys')).first.values.first, 1);
    await upgraded.close();
    await dir.delete(recursive: true);
  });
}
