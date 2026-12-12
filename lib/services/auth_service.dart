import 'package:sqflite/sqflite.dart';

import '../models/user.dart';
import 'authorization.dart';
import 'database_service.dart';
import 'exceptions.dart';
import 'password_hasher.dart';
import 'session_store.dart';

/// Kayıt, giriş, çıkış ve oturum geri yükleme işlemleri.
class AuthService {
  AuthService({
    DatabaseService? database,
    SessionStore? sessionStore,
    PasswordHasher? hasher,
  }) : _database = database ?? DatabaseService.instance,
       _session = sessionStore ?? SessionStore(),
       _hasher = hasher ?? const PasswordHasher();

  final DatabaseService _database;
  final SessionStore _session;
  final PasswordHasher _hasher;

  /// Herkese açık kayıt. Rol seçilemez: yalnızca öğrenci hesabı açılır ve
  /// oturum hemen başlatılır.
  Future<User> register({
    required String fullName,
    required String email,
    required String password,
    String? department,
  }) async {
    final user = await _createUser(
      fullName: fullName,
      email: email,
      password: password,
      role: UserRole.student,
      department: department,
    );
    await _session.saveUserId(user.id!);
    return user;
  }

  /// Öğretim üyesi hesabı oluşturur. Yalnızca yönetici yapabilir; yöneticinin
  /// oturumu değişmez.
  Future<User> createAcademic({
    required User? currentUser,
    required String fullName,
    required String email,
    required String password,
    String? department,
  }) async {
    Authorization.requireAdmin(currentUser, action: 'Öğretim üyesi eklemeyi');
    return _createUser(
      fullName: fullName,
      email: email,
      password: password,
      role: UserRole.academic,
      department: department,
    );
  }

  Future<User> _createUser({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
    String? department,
  }) async {
    final name = fullName.trim();
    final mail = email.trim().toLowerCase();
    if (name.length < 3) {
      throw const ValidationException('Ad soyad en az 3 karakter olmalı.');
    }
    if (!mail.contains('@')) {
      throw const ValidationException('Geçerli bir e-posta adresi girin.');
    }
    if (password.length < 6) {
      throw const ValidationException('Şifre en az 6 karakter olmalı.');
    }

    final db = await _database.database;
    final salt = _hasher.generateSalt();
    final user = User(
      fullName: name,
      email: mail,
      role: role,
      department: (department?.trim().isEmpty ?? true)
          ? null
          : department!.trim(),
      createdAt: DateTime.now(),
    );

    try {
      final id = await db.insert('users', {
        ...user.toMap(),
        'password_hash': _hasher.hash(password, salt),
        'salt': salt,
      });
      return user.copyWith(id: id);
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw const AuthException('Bu e-posta adresiyle zaten bir hesap var.');
      }
      rethrow;
    }
  }

  Future<User> login({required String email, required String password}) async {
    final db = await _database.database;
    final rows = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );

    // Güvenlik için "e-posta yok" ve "şifre yanlış" aynı mesajı verir.
    const invalid = AuthException('E-posta veya şifre hatalı.');
    if (rows.isEmpty) throw invalid;

    final row = rows.first;
    final ok = _hasher.verify(
      password,
      row['salt'] as String,
      row['password_hash'] as String,
    );
    if (!ok) throw invalid;

    final user = User.fromMap(row);
    await _session.saveUserId(user.id!);
    return user;
  }

  /// Uygulama açılışında kayıtlı oturumu geri yükler.
  Future<User?> restoreSession() async {
    final id = await _session.readUserId();
    if (id == null) return null;
    final user = await getUserById(id);
    if (user == null) await _session.clear();
    return user;
  }

  Future<void> logout() => _session.clear();

  Future<User?> getUserById(int id) async {
    final db = await _database.database;
    final rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : User.fromMap(rows.first);
  }

  /// Öğrencilerin hoca seçebilmesi için tüm öğretim üyelerini listeler.
  Future<List<User>> getAcademics() async {
    final db = await _database.database;
    final rows = await db.query(
      'users',
      columns: ['id', 'full_name', 'email', 'role', 'department', 'created_at'],
      where: 'role = ?',
      whereArgs: [UserRole.academic.dbValue],
      orderBy: 'full_name COLLATE NOCASE',
    );
    return rows.map(User.fromMap).toList();
  }
}
