import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ofis_saati/services/database_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Eski sürümlerden sürüm 3'e geçişi, eski şemayla elle kurulmuş
/// veritabanları üzerinde dener.
void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfiNoIsolate;
  late Directory dir;

  setUp(() async => dir = await Directory.systemTemp.createTemp('ofis_mig'));
  tearDown(() => dir.delete(recursive: true));

  const now = '2026-12-12T10:00:00';
  const start = '2030-01-01T10:00:00.000';
  const end = '2030-01-01T10:30:00.000';

  /// Sürüm 1 ya da 2 şemasında bir veritabanı kurar ve örnek veri ekler:
  /// 1 öğretim üyesi, 1 öğrenci, 1 zaman dilimi, 1 onaylı randevu
  /// (+ sürüm 2'de bir yönetici).
  Future<String> buildOldDb(int version) async {
    final path = '${dir.path}/v$version.db';
    final roles = version == 2
        ? "'student', 'academic', 'admin'"
        : "'student', 'academic'";
    final db = await factory.openDatabase(path,
        options: OpenDatabaseOptions(
          version: version,
          onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
          onCreate: (d, _) async {
            await d.execute('''CREATE TABLE users (
              id INTEGER PRIMARY KEY AUTOINCREMENT, full_name TEXT NOT NULL,
              email TEXT NOT NULL UNIQUE COLLATE NOCASE,
              password_hash TEXT NOT NULL, salt TEXT NOT NULL,
              role TEXT NOT NULL CHECK (role IN ($roles)),
              department TEXT, created_at TEXT NOT NULL)''');
            await d.execute('''CREATE TABLE time_slots (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              academic_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
              start_time TEXT NOT NULL, end_time TEXT NOT NULL, location TEXT,
              created_at TEXT NOT NULL, CHECK (end_time > start_time))''');
            await d.execute('''CREATE TABLE appointments (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              slot_id INTEGER NOT NULL REFERENCES time_slots(id) ON DELETE CASCADE,
              student_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
              topic TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'pending',
              created_at TEXT NOT NULL, updated_at TEXT)''');
            for (final t in [
              "trg_slot_owner_must_be_academic BEFORE INSERT ON time_slots WHEN (SELECT role FROM users WHERE id = NEW.academic_id) IS NOT 'academic'",
              "trg_appointment_owner_must_be_student BEFORE INSERT ON appointments WHEN (SELECT role FROM users WHERE id = NEW.student_id) IS NOT 'student'",
              "trg_user_role_immutable BEFORE UPDATE OF role ON users WHEN NEW.role IS NOT OLD.role",
              if (version == 2)
                "trg_single_admin BEFORE INSERT ON users WHEN NEW.role = 'admin' AND EXISTS (SELECT 1 FROM users WHERE role = 'admin')",
            ]) {
              await d.execute(
                  "CREATE TRIGGER $t BEGIN SELECT RAISE(ABORT, 'x'); END");
            }
          },
        ));
    Future<int> user(String role, String mail) => db.insert('users', {
          'full_name': mail, 'email': mail, 'password_hash': 'h',
          'salt': 's', 'role': role, 'created_at': now,
        });
    final hoca = await user('academic', 'hoca@uni.edu.tr');
    final ogr = await user('student', 'ogr@uni.edu.tr');
    if (version == 2) await user('admin', 'admin@ofissaati.com');
    final slot = await db.insert('time_slots', {
      'academic_id': hoca, 'start_time': start, 'end_time': end,
      'created_at': now,
    });
    await db.insert('appointments', {
      'slot_id': slot, 'student_id': ogr, 'topic': 'Proje',
      'status': 'approved', 'created_at': now,
    });
    await db.close();
    return path;
  }

  Future<void> expectMigrated(String path) async {
    final service = DatabaseService(factory: factory, databasePath: path);
    final db = await service.database;

    expect(await db.getVersion(), DatabaseService.dbVersion);
    final users = await db.query('users', orderBy: 'id');
    expect(users.map((u) => '${u['id']}:${u['role']}'),
        ['1:academic', '2:student']);
    // users yeniden kurulurken ilişkili kayıtlar silinmemeli (CASCADE).
    expect(await db.query('time_slots'), hasLength(1));
    expect((await db.query('appointments')).single['status'], 'approved');

    // Rol kısıtı yeniden yalnızca öğrenci/öğretim üyesi.
    expect(
      db.insert('users', {
        'full_name': 'Yönetici', 'email': 'yeni@x.com', 'password_hash': 'h',
        'salt': 's', 'role': 'admin', 'created_at': now,
      }),
      throwsA(isA<DatabaseException>()),
    );
    // Tetikleyiciler çalışıyor: öğrenci adına zaman dilimi eklenemez.
    expect(
      db.insert('time_slots', {
        'academic_id': 2, 'start_time': start, 'end_time': end,
        'created_at': now,
      }),
      throwsA(isA<DatabaseException>()),
    );
    final triggers = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'trigger' ORDER BY name");
    expect(triggers.map((t) => t['name']), [
      'trg_appointment_owner_must_be_student',
      'trg_slot_owner_must_be_academic',
      'trg_user_role_immutable',
    ]);
    expect((await db.rawQuery('PRAGMA foreign_keys')).first.values.first, 1);
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    await service.close();
  }

  test('sürüm 1 veritabanı olduğu gibi sürüm 3\'e geçer', () async {
    await expectMigrated(await buildOldDb(1));
  });

  test('sürüm 2 veritabanında yönetici silinir, diğer veriler korunur',
      () async {
    await expectMigrated(await buildOldDb(2));
  });
}
