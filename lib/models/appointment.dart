/// Randevu durumları. Veritabanında [dbValue] olarak saklanır.
enum AppointmentStatus {
  pending('pending', 'Onay Bekliyor'),
  approved('approved', 'Onaylandı'),
  rejected('rejected', 'Reddedildi'),
  cancelled('cancelled', 'İptal Edildi');

  const AppointmentStatus(this.dbValue, this.label);

  final String dbValue;
  final String label;

  /// Bu durumdaki randevu zaman dilimini meşgul eder mi?
  bool get blocksSlot =>
      this == AppointmentStatus.pending || this == AppointmentStatus.approved;

  static AppointmentStatus fromDb(String value) =>
      AppointmentStatus.values.firstWhere((s) => s.dbValue == value);
}

/// Öğrencinin bir zaman dilimi için aldığı randevu.
class Appointment {
  const Appointment({
    this.id,
    required this.slotId,
    required this.studentId,
    required this.topic,
    this.status = AppointmentStatus.pending,
    required this.createdAt,
    this.updatedAt,
    this.studentName,
    this.academicName,
    this.startTime,
    this.endTime,
    this.location,
  });

  final int? id;
  final int slotId;
  final int studentId;
  final String topic;
  final AppointmentStatus status;
  final DateTime createdAt;
  final DateTime? updatedAt;

  /// JOIN sorgularından gelen, tabloya yazılmayan gösterim alanları.
  final String? studentName;
  final String? academicName;
  final DateTime? startTime;
  final DateTime? endTime;
  final String? location;

  factory Appointment.fromMap(Map<String, Object?> map) => Appointment(
        id: map['id'] as int?,
        slotId: map['slot_id'] as int,
        studentId: map['student_id'] as int,
        topic: map['topic'] as String,
        status: AppointmentStatus.fromDb(map['status'] as String),
        createdAt: DateTime.parse(map['created_at'] as String),
        updatedAt: map['updated_at'] == null
            ? null
            : DateTime.parse(map['updated_at'] as String),
        studentName: map['student_name'] as String?,
        academicName: map['academic_name'] as String?,
        startTime: map['start_time'] == null
            ? null
            : DateTime.parse(map['start_time'] as String),
        endTime: map['end_time'] == null
            ? null
            : DateTime.parse(map['end_time'] as String),
        location: map['location'] as String?,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'slot_id': slotId,
        'student_id': studentId,
        'topic': topic,
        'status': status.dbValue,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
      };
}
