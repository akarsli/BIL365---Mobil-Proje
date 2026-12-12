import 'package:ofis_saati/services/auth_service.dart';
import 'package:ofis_saati/services/database_service.dart';
import 'package:ofis_saati/services/password_hasher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Testlerde hız için az turlu özetleme. Veritabanı (yönetici hesabı) ve
/// AuthService aynı ayarı kullanmalı.
const testHasher = PasswordHasher(iterations: 10);

/// Her test için temiz, bellekte çalışan bir SQLite veritabanı.
DatabaseService createTestDatabase() {
  sqfliteFfiInit();
  SharedPreferences.setMockInitialValues({});
  return DatabaseService(
    factory: databaseFactoryFfiNoIsolate,
    databasePath: inMemoryDatabasePath,
    hasher: testHasher,
  );
}

AuthService createTestAuth(DatabaseService db) =>
    AuthService(database: db, hasher: testHasher);
