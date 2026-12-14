import '../models/time_slot.dart';
import '../models/user.dart';
import 'authorization.dart';
import 'database_service.dart';
import 'exceptions.dart';

/// Zaman dilimi işlemleri. Ekleme/silme yalnızca öğretim üyesine açıktır.
class TimeSlotService {
  TimeSlotService({DatabaseService? database})
      : _database = database ?? DatabaseService.instance;

  final DatabaseService _database;

  static const String _activeStatuses = "('pending', 'approved')";

  Future<TimeSlot> createSlot({
    required User? currentUser,
    required DateTime start,
    required DateTime end,
    String? location,
  }) async {
    final user = Authorization.requireAcademic(
      currentUser,
      action: 'Zaman dilimi oluşturmayı',
    );
    if (!end.isAfter(start)) {
      throw const ValidationException(
          'Bitiş saati başlangıç saatinden sonra olmalı.');
    }
    if (start.isBefore(DateTime.now())) {
      throw const ValidationException('Geçmiş bir zamana dilim eklenemez.');
    }

    final db = await _database.database;
    final overlap = await db.rawQuery(
      'SELECT 1 FROM time_slots WHERE academic_id = ? '
      'AND start_time < ? AND end_time > ? LIMIT 1',
      [user.id, end.toIso8601String(), start.toIso8601String()],
    );
    if (overlap.isNotEmpty) {
      throw const ValidationException(
          'Bu zaman aralığı mevcut bir dilimle çakışıyor.');
    }

    final slot = TimeSlot(
      academicId: user.id!,
      startTime: start,
      endTime: end,
      location: (location?.trim().isEmpty ?? true) ? null : location!.trim(),
      createdAt: DateTime.now(),
    );
    final id = await db.insert('time_slots', slot.toMap());
    return TimeSlot.fromMap({...slot.toMap(), 'id': id});
  }

  Future<void> deleteSlot({
    required User? currentUser,
    required int slotId,
  }) async {
    final user = Authorization.requireAcademic(
      currentUser,
      action: 'Zaman dilimi silmeyi',
    );
    final db = await _database.database;
    final rows = await db.query('time_slots',
        columns: ['academic_id'], where: 'id = ?', whereArgs: [slotId]);
    if (rows.isEmpty) {
      throw const ValidationException('Zaman dilimi bulunamadı.');
    }
    Authorization.requireOwner(user, rows.first['academic_id'] as int);

    // Randevu kaydı olan dilim (reddedilmiş veya iptal edilmiş olsa bile)
    // silinemez; aksi halde ON DELETE CASCADE öğrencinin randevusunu ve
    // geçmişini de sessizce silerdi.
    final history = await db.query('appointments',
        columns: ['id'], where: 'slot_id = ?', whereArgs: [slotId], limit: 1);
    if (history.isNotEmpty) {
      throw const ValidationException(
          'Randevu talebi almış bir zaman dilimi silinemez.');
    }

    await db.delete('time_slots', where: 'id = ?', whereArgs: [slotId]);
  }

  /// Öğretim üyesinin kendi dilimleri (dolu/boş bilgisiyle).
  Future<List<TimeSlot>> getMySlots(User? currentUser) async {
    final user = Authorization.requireAcademic(currentUser);
    final db = await _database.database;
    final rows = await db.rawQuery('''
      SELECT s.*, u.full_name AS academic_name,
        EXISTS (SELECT 1 FROM appointments a WHERE a.slot_id = s.id
                AND a.status IN $_activeStatuses) AS is_booked,
        EXISTS (SELECT 1 FROM appointments a WHERE a.slot_id = s.id)
          AS has_history
      FROM time_slots s JOIN users u ON u.id = s.academic_id
      WHERE s.academic_id = ?
      ORDER BY s.start_time
    ''', [user.id]);
    return rows.map(TimeSlot.fromMap).toList();
  }

  /// Öğrencinin görebileceği gelecekteki boş dilimler.
  Future<List<TimeSlot>> getAvailableSlots({
    required User? currentUser,
    int? academicId,
  }) async {
    Authorization.requireLogin(currentUser);
    final db = await _database.database;
    final rows = await db.rawQuery('''
      SELECT s.*, u.full_name AS academic_name, 0 AS is_booked
      FROM time_slots s JOIN users u ON u.id = s.academic_id
      WHERE s.start_time > ?
        ${academicId != null ? 'AND s.academic_id = ?' : ''}
        AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.slot_id = s.id
                        AND a.status IN $_activeStatuses)
      ORDER BY s.start_time
    ''', [DateTime.now().toIso8601String(), ?academicId]);
    return rows.map(TimeSlot.fromMap).toList();
  }
}
