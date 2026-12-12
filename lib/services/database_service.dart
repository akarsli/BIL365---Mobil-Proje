import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// SQLite bağlantısını yöneten tekil (singleton) servis.
///
/// Tablolar, yabancı anahtarlar, CHECK kısıtları ve tetikleyiciler (trigger)
/// burada tanımlanır. Rol bazlı güvenlik kurallarının bir kısmı veritabanı
/// seviyesinde de uygulanır; servis katmanı atlanırsa bile ihlal engellenir.
class DatabaseService {
  DatabaseService({DatabaseFactory? factory, String? databasePath})
      : _factory = factory ?? databaseFactory,
        _path = databasePath;

  /// Uygulama genelinde kullanılan örnek.
  static DatabaseService instance = DatabaseService();

  static const String dbName = 'ofis_saati.db';
  static const int dbVersion = 1;

  final DatabaseFactory _factory;
  final String? _path;
  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = _path ?? p.join(await _factory.getDatabasesPath(), dbName);
    return _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: dbVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _onCreate,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();

    batch.execute('''
      CREATE TABLE users (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name     TEXT    NOT NULL,
        email         TEXT    NOT NULL UNIQUE COLLATE NOCASE,
        password_hash TEXT    NOT NULL,
        salt          TEXT    NOT NULL,
        role          TEXT    NOT NULL CHECK (role IN ('student', 'academic')),
        department    TEXT,
        created_at    TEXT    NOT NULL
      )
    ''');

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
        'CREATE INDEX idx_slots_academic ON time_slots(academic_id, start_time)');
    batch.execute(
        'CREATE INDEX idx_appointments_student ON appointments(student_id)');

    // Aynı zaman dilimine ikinci kişi randevu alamaz: aktif (bekleyen veya
    // onaylı) randevu her dilim için en fazla bir tane olabilir.
    batch.execute('''
      CREATE UNIQUE INDEX uq_active_appointment_per_slot
      ON appointments(slot_id) WHERE status IN ('pending', 'approved')
    ''');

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

    await batch.commit(noResult: true);
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
