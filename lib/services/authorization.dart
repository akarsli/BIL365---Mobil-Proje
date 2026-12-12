import '../models/user.dart';
import 'exceptions.dart';

/// Rol bazlı yetki kontrolleri. Her servis metodu, işlemi yapmadan önce
/// buradaki kontrolleri çağırır.
class Authorization {
  Authorization._();

  /// Oturum açılmış olmalı.
  static User requireLogin(User? user) {
    if (user == null || user.id == null) {
      throw const AuthorizationException('Bu işlem için giriş yapmalısınız.');
    }
    return user;
  }

  /// Kullanıcı belirtilen role sahip olmalı.
  static User requireRole(User? user, UserRole role, {String? action}) {
    final u = requireLogin(user);
    if (u.role != role) {
      throw AuthorizationException(
        '${action ?? 'Bu işlemi'} yalnızca ${role.label} rolündeki '
        'kullanıcılar yapabilir.',
      );
    }
    return u;
  }

  static User requireAcademic(User? user, {String? action}) =>
      requireRole(user, UserRole.academic, action: action);

  static User requireStudent(User? user, {String? action}) =>
      requireRole(user, UserRole.student, action: action);

  static User requireAdmin(User? user, {String? action}) =>
      requireRole(user, UserRole.admin, action: action);

  /// Kaydın sahibi oturumdaki kullanıcı olmalı.
  static void requireOwner(User user, int ownerId) {
    if (user.id != ownerId) {
      throw const AuthorizationException(
        'Bu kayıt üzerinde işlem yapma yetkiniz yok.',
      );
    }
  }
}
