/// Öğretim üyesinin oluşturduğu ofis saati zaman dilimi.
class TimeSlot {
  const TimeSlot({
    this.id,
    required this.academicId,
    required this.startTime,
    required this.endTime,
    this.location,
    required this.createdAt,
    this.academicName,
    this.isBooked = false,
    this.hasHistory = false,
  });

  final int? id;
  final int academicId;
  final DateTime startTime;
  final DateTime endTime;
  final String? location;
  final DateTime createdAt;

  /// Sorgularda JOIN ile doldurulan, tabloya yazılmayan alanlar.
  final String? academicName;
  final bool isBooked;

  /// Durumu ne olursa olsun (reddedilmiş/iptal dahil) bu dilime bağlı
  /// randevu kaydı var mı? Varsa dilim silinemez.
  final bool hasHistory;

  Duration get duration => endTime.difference(startTime);
  bool get isPast => endTime.isBefore(DateTime.now());

  factory TimeSlot.fromMap(Map<String, Object?> map) => TimeSlot(
        id: map['id'] as int?,
        academicId: map['academic_id'] as int,
        startTime: DateTime.parse(map['start_time'] as String),
        endTime: DateTime.parse(map['end_time'] as String),
        location: map['location'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
        academicName: map['academic_name'] as String?,
        isBooked: (map['is_booked'] as int? ?? 0) == 1,
        hasHistory: (map['has_history'] as int? ?? 0) == 1,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'academic_id': academicId,
        'start_time': startTime.toIso8601String(),
        'end_time': endTime.toIso8601String(),
        'location': location,
        'created_at': createdAt.toIso8601String(),
      };
}
