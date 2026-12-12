import 'package:shared_preferences/shared_preferences.dart';

/// Oturum açan kullanıcının kimliğini cihazda saklar; uygulama yeniden
/// açıldığında kullanıcı tekrar giriş yapmak zorunda kalmaz.
class SessionStore {
  static const String _userIdKey = 'session_user_id';

  Future<void> saveUserId(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_userIdKey, userId);
  }

  Future<int?> readUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_userIdKey);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userIdKey);
  }
}
