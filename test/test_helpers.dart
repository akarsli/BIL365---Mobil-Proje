import 'package:ofis_saati/services/database_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Her test için temiz, bellekte çalışan bir SQLite veritabanı.
DatabaseService createTestDatabase() {
  sqfliteFfiInit();
  SharedPreferences.setMockInitialValues({});
  return DatabaseService(
    factory: databaseFactoryFfiNoIsolate,
    databasePath: inMemoryDatabasePath,
  );
}
