import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'password_hasher.dart';

/// SQLite bağlantısını yöneten tekil (singleton) servis.
///
/// Tablolar, yabancı anahtarlar, CHECK kısıtları ve tetikleyiciler (trigger)
/// burada tanımlanır. Rol bazlı güvenlik kurallarının bir kısmı veritabanı
/// seviyesinde de uygulanır; servis katmanı atlanırsa bile ihlal engellenir.
class DatabaseService {
  DatabaseService({
    DatabaseFactory? factory,
    String? databasePath,
    PasswordHasher? hasher,
  }) : _factory = factory ?? databaseFactory,
       _path = databasePath,
       _hasher = hasher ?? const PasswordHasher();

  /// Uygulama genelinde kullanılan örnek.
  static DatabaseService instance = DatabaseService();

  static const String dbName = 'ofis_saati.db';

  /// Sürüm geçmişi:
  /// 1: users, time_slots, appointments
  /// 2: 'admin' rolü, tek yönetici kuralı, varsayılan yönetici hesabı
  static const int dbVersion = 2;

  /// Veritabanı ilk oluşturulurken açılan yönetici hesabı.
  /// İlk girişten sonra şifrenin değiştirilmesi önerilir.
  static const String adminEmail = 'admin@ofissaati.com';
  static const String adminDefaultPassword = 'Admin123';
  static const String adminName = 'Sistem Yöneticisi';

  final DatabaseFactory _factory;
  final String? _path;
  final PasswordHasher _hasher;
  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = _path ?? p.join(await _factory.getDatabasesPath(), dbName);
    return _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: dbVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        // Yabancı anahtarlar oluşturma/geçiş bittikten sonra açılır. Geçişte
        // users tablosu yeniden kurulurken açık olsaydı, DROP TABLE ilişkili
        // zaman dilimlerini ve randevuları (ON DELETE CASCADE) silerdi.
        onOpen: (db) => db.execute('PRAGMA foreign_keys = ON'),
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();

    _createUsersTable(batch, 'users');

    batch.execute('''
      CREATE TABLE time_slots (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        academic_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        start_time  TEXT    NOT NULL,
        end_time    TEXT    NOT NULL,
        location    TEXT,
        created_at  TEXT    NOT NULL,
        CHECK (end_time > start_time)
      )
    ''');

    batch.execute('''
      CREATE TABLE appointments (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        slot_id    INTEGER NOT NULL REFERENCES time_slots(id) ON DELETE CASCADE,
        student_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        topic      TEXT    NOT NULL CHECK (length(trim(topic)) > 0),
        status     TEXT    NOT NULL DEFAULT 'pending'
                   CHECK (status IN ('pending', 'approved', 'rejected', 'cancelled')),
        created_at TEXT    NOT NULL,
        updated_at TEXT
      )
    ''');

    batch.execute(
      'CREATE INDEX idx_slots_academic ON time_slots(academic_id, start_time)',
    );
    batch.execute(
      'CREATE INDEX idx_appointments_student ON appointments(student_id)',
    );

    // Aynı zaman dilimine ikinci kişi randevu alamaz: aktif (bekleyen veya
    // onaylı) randevu her dilim için en fazla bir tane olabilir.
    batch.execute('''
      CREATE UNIQUE INDEX uq_active_appointment_per_slot
      ON appointments(slot_id) WHERE status IN ('pending', 'approved')
    ''');

    _createTriggers(batch);
    await batch.commit(noResult: true);
    await _seedAdmin(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // SQLite CHECK kısıtını değiştiremediği için users tablosu yeni
      // kısıtla yeniden kurulur; tüm kayıtlar ve id'ler korunur.
      final batch = db.batch();
      for (final trigger in _triggerNames) {
        batch.execute('DROP TRIGGER IF EXISTS $trigger');
      }
      _createUsersTable(batch, 'users_new');
      batch.execute('''
        INSERT INTO users_new
          (id, full_name, email, password_hash, salt, role, department, created_at)
        SELECT id, full_name, email, password_hash, salt, role, department, created_at
        FROM users
      ''');
      batch.execute('DROP TABLE users');
      batch.execute('ALTER TABLE users_new RENAME TO users');
      _createTriggers(batch);
      await batch.commit(noResult: true);
      await _seedAdmin(db);
    }
  }

  void _createUsersTable(Batch batch, String name) {
    batch.execute('''
      CREATE TABLE $name (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name     TEXT    NOT NULL,
        email         TEXT    NOT NULL UNIQUE COLLATE NOCASE,
        password_hash TEXT    NOT NULL,
        salt          TEXT    NOT NULL,
        role          TEXT    NOT NULL
                      CHECK (role IN ('student', 'academic', 'admin')),
        department    TEXT,
        created_at    TEXT    NOT NULL
      )
    ''');
  }

  static const List<String> _triggerNames = [
    'trg_slot_owner_must_be_academic',
    'trg_appointment_owner_must_be_student',
    'trg_user_role_immutable',
    'trg_single_admin',
  ];

  void _createTriggers(Batch batch) {
    // Rol kuralı: zaman dilimini yalnızca öğretim üyesi oluşturabilir.
    batch.execute('''
      CREATE TRIGGER trg_slot_owner_must_be_academic
      BEFORE INSERT ON time_slots
      WHEN (SELECT role FROM users WHERE id = NEW.academic_id) IS NOT 'academic'
      BEGIN
        SELECT RAISE(ABORT, 'ROLE_VIOLATION: only academics can create time slots');
      END
    ''');

    // Rol kuralı: randevuyu yalnızca öğrenci alabilir.
    batch.execute('''
      CREATE TRIGGER trg_appointment_owner_must_be_student
      BEFORE INSERT ON appointments
      WHEN (SELECT role FROM users WHERE id = NEW.student_id) IS NOT 'student'
      BEGIN
        SELECT RAISE(ABORT, 'ROLE_VIOLATION: only students can book appointments');
      END
    ''');

    // Kullanıcının rolü sonradan değiştirilemez.
    batch.execute('''
      CREATE TRIGGER trg_user_role_immutable
      BEFORE UPDATE OF role ON users
      WHEN NEW.role IS NOT OLD.role
      BEGIN
        SELECT RAISE(ABORT, 'ROLE_VIOLATION: role cannot be changed');
      END
    ''');

    // Sistemde yalnızca bir yönetici olabilir.
    batch.execute('''
      CREATE TRIGGER trg_single_admin
      BEFORE INSERT ON users
      WHEN NEW.role = 'admin'
        AND EXISTS (SELECT 1 FROM users WHERE role = 'admin')
      BEGIN
        SELECT RAISE(ABORT, 'ROLE_VIOLATION: only one admin is allowed');
      END
    ''');
  }

  /// Yönetici hesabı yoksa varsayılan bilgilerle oluşturur.
  Future<void> _seedAdmin(DatabaseExecutor db) async {
    final existing = await db.rawQuery(
      "SELECT 1 FROM users WHERE role = 'admin' LIMIT 1",
    );
    if (existing.isNotEmpty) return;
    final salt = _hasher.generateSalt();
    await db.insert('users', {
      'full_name': adminName,
      'email': adminEmail,
      'password_hash': _hasher.hash(adminDefaultPassword, salt),
      'salt': salt,
      'role': 'admin',
      'department': null,
      'created_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
