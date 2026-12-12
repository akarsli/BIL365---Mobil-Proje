/// Servis katmanının fırlattığı, kullanıcıya gösterilebilir hatalar.
class AppException implements Exception {
  const AppException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Giriş/kayıt hataları (yanlış şifre, kayıtlı e-posta vb.).
class AuthException extends AppException {
  const AuthException(super.message);
}

/// Kullanıcının rolü bu işlem için yetkili değil.
class AuthorizationException extends AppException {
  const AuthorizationException(super.message);
}

/// Geçersiz veri (boş konu, ters zaman aralığı vb.).
class ValidationException extends AppException {
  const ValidationException(super.message);
}

/// Zaman dilimi başka bir öğrenci tarafından alınmış.
class SlotUnavailableException extends AppException {
  const SlotUnavailableException(
      [super.message = 'Bu zaman dilimi başka bir öğrenci tarafından alındı.']);
}
