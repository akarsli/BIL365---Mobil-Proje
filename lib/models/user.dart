/// Kullanıcı rolleri. Veritabanında [dbValue] olarak saklanır.
enum UserRole {
  student('student', 'Öğrenci'),
  academic('academic', 'Öğretim Üyesi'),
  admin('admin', 'Yönetici');

  const UserRole(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static UserRole fromDb(String value) =>
      UserRole.values.firstWhere((r) => r.dbValue == value);
}

/// Sistemdeki kullanıcı (öğrenci veya öğretim üyesi).
///
/// Şifre özeti (hash) ve tuz (salt) bu modelde tutulmaz; yalnızca
/// [AuthService] içinde veritabanıyla çalışılırken kullanılır.
class User {
  const User({
    this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.department,
    required this.createdAt,
  });

  final int? id;
  final String fullName;
  final String email;
  final UserRole role;
  final String? department;
  final DateTime createdAt;

  bool get isStudent => role == UserRole.student;
  bool get isAcademic => role == UserRole.academic;
  bool get isAdmin => role == UserRole.admin;

  factory User.fromMap(Map<String, Object?> map) => User(
    id: map['id'] as int?,
    fullName: map['full_name'] as String,
    email: map['email'] as String,
    role: UserRole.fromDb(map['role'] as String),
    department: map['department'] as String?,
    createdAt: DateTime.parse(map['created_at'] as String),
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'full_name': fullName,
    'email': email,
    'role': role.dbValue,
    'department': department,
    'created_at': createdAt.toIso8601String(),
  };

  User copyWith({int? id, String? fullName, String? department}) => User(
    id: id ?? this.id,
    fullName: fullName ?? this.fullName,
    email: email,
    role: role,
    department: department ?? this.department,
    createdAt: createdAt,
  );
}
