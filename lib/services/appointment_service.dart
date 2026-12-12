import 'package:sqflite/sqflite.dart';

import '../models/appointment.dart';
import '../models/user.dart';
import 'authorization.dart';
import 'database_service.dart';
import 'exceptions.dart';

/// Randevu işlemleri. Randevu alma/iptal öğrenciye, onay/ret öğretim
/// üyesine açıktır.
class AppointmentService {
  AppointmentService({DatabaseService? database})
      : _database = database ?? DatabaseService.instance;

  final DatabaseService _database;

  static const String _select = '''
    SELECT a.*, st.full_name AS student_name, ac.full_name AS academic_name,
           s.start_time, s.end_time, s.location, s.academic_id
    FROM appointments a
    JOIN time_slots s ON s.id = a.slot_id
    JOIN users st ON st.id = a.student_id
    JOIN users ac ON ac.id = s.academic_id
  ''';

  Future<Appointment> book({
    required User? currentUser,
    required int slotId,
    required String topic,
  }) async {
    final user = Authorization.requireStudent(
      currentUser,
      action: 'Randevu almayı',
    );
    if (topic.trim().isEmpty) {
      throw const ValidationException('Görüşme konusu boş bırakılamaz.');
    }

    final db = await _database.database;
    final slot = await db.query('time_slots',
        where: 'id = ?', whereArgs: [slotId], limit: 1);
    if (slot.isEmpty) {
      throw const ValidationException('Zaman dilimi bulunamadı.');
    }
    if (DateTime.parse(slot.first['start_time'] as String)
        .isBefore(DateTime.now())) {
      throw const ValidationException('Geçmiş bir dilime randevu alınamaz.');
    }

    final appointment = Appointment(
      slotId: slotId,
      studentId: user.id!,
      topic: topic.trim(),
      createdAt: DateTime.now(),
    );
    try {
      final id = await db.insert('appointments', appointment.toMap());
      return (await _getById(db, id))!;
    } on DatabaseException catch (e) {
      // Veritabanındaki tekil indeks aynı dilime ikinci randevuyu engeller.
      if (e.isUniqueConstraintError()) throw const SlotUnavailableException();
      rethrow;
    }
  }

  Future<void> cancel({
    required User? currentUser,
    required int appointmentId,
  }) async {
    final user = Authorization.requireStudent(
      currentUser,
      action: 'Randevu iptal etmeyi',
    );
    final db = await _database.database;
    final appt = await _getById(db, appointmentId);
    if (appt == null) {
      throw const ValidationException('Randevu bulunamadı.');
    }
    Authorization.requireOwner(user, appt.studentId);
    if (!appt.status.blocksSlot) {
      throw const ValidationException('Bu randevu zaten sonuçlanmış.');
    }
    await _setStatus(db, appointmentId, AppointmentStatus.cancelled);
  }

  Future<void> approve({required User? currentUser, required int appointmentId}) =>
      _decide(currentUser, appointmentId, AppointmentStatus.approved);

  Future<void> reject({required User? currentUser, required int appointmentId}) =>
      _decide(currentUser, appointmentId, AppointmentStatus.rejected);

  Future<void> _decide(
    User? currentUser,
    int appointmentId,
    AppointmentStatus status,
  ) async {
    final user = Authorization.requireAcademic(
      currentUser,
      action: 'Randevu onaylama/reddetmeyi',
    );
    final db = await _database.database;
    final rows = await db.rawQuery(
        '$_select WHERE a.id = ? LIMIT 1', [appointmentId]);
    if (rows.isEmpty) {
      throw const ValidationException('Randevu bulunamadı.');
    }
    Authorization.requireOwner(user, rows.first['academic_id'] as int);
    if (AppointmentStatus.fromDb(rows.first['status'] as String) !=
        AppointmentStatus.pending) {
      throw const ValidationException(
          'Yalnızca onay bekleyen randevular güncellenebilir.');
    }
    await _setStatus(db, appointmentId, status);
  }

  /// Öğrencinin kendi randevuları.
  Future<List<Appointment>> getMyAppointments(User? currentUser) async {
    final user = Authorization.requireStudent(currentUser);
    final db = await _database.database;
    final rows = await db.rawQuery(
        '$_select WHERE a.student_id = ? ORDER BY s.start_time DESC',
        [user.id]);
    return rows.map(Appointment.fromMap).toList();
  }

  /// Öğretim üyesinin belirli bir gündeki randevuları.
  Future<List<Appointment>> getAcademicAppointmentsForDay(
    User? currentUser,
    DateTime day,
  ) async {
    final user = Authorization.requireAcademic(currentUser);
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    final db = await _database.database;
    final rows = await db.rawQuery(
      '$_select WHERE s.academic_id = ? AND s.start_time >= ? '
      'AND s.start_time < ? ORDER BY s.start_time',
      [user.id, start.toIso8601String(), end.toIso8601String()],
    );
    return rows.map(Appointment.fromMap).toList();
  }

  /// Öğretim üyesine gelen, onay bekleyen randevular.
  Future<List<Appointment>> getPendingForAcademic(User? currentUser) async {
    final user = Authorization.requireAcademic(currentUser);
    final db = await _database.database;
    final rows = await db.rawQuery(
      "$_select WHERE s.academic_id = ? AND a.status = 'pending' "
      'ORDER BY s.start_time',
      [user.id],
    );
    return rows.map(Appointment.fromMap).toList();
  }

  Future<Appointment?> _getById(Database db, int id) async {
    final rows = await db.rawQuery('$_select WHERE a.id = ? LIMIT 1', [id]);
    return rows.isEmpty ? null : Appointment.fromMap(rows.first);
  }

  Future<void> _setStatus(
      Database db, int id, AppointmentStatus status) async {
    await db.update(
      'appointments',
      {'status': status.dbValue, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
