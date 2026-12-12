import 'package:flutter/foundation.dart';

import '../models/user.dart';
import 'auth_service.dart';
import 'exceptions.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Oturum durumunu tüm uygulamaya yayan sağlayıcı (Provider).
/// Ekranlar `context.watch<AuthProvider>().currentUser` ile kullanıcıya erişir.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? authService})
      : _auth = authService ?? AuthService();

  final AuthService _auth;

  AuthStatus _status = AuthStatus.unknown;
  User? _currentUser;
  bool _isBusy = false;

  AuthStatus get status => _status;
  User? get currentUser => _currentUser;
  bool get isBusy => _isBusy;
  AuthService get service => _auth;

  Future<void> init() async {
    try {
      _currentUser = await _auth.restoreSession();
    } catch (_) {
      _currentUser = null;
    }
    _status = _currentUser == null
        ? AuthStatus.unauthenticated
        : AuthStatus.authenticated;
    notifyListeners();
  }

  /// Başarılıysa null, değilse kullanıcıya gösterilecek hata mesajı döner.
  Future<String?> login(String email, String password) =>
      _run(() => _auth.login(email: email, password: password));

  Future<String?> register({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
    String? department,
  }) =>
      _run(() => _auth.register(
            fullName: fullName,
            email: email,
            password: password,
            role: role,
            department: department,
          ));

  Future<void> logout() async {
    await _auth.logout();
    _currentUser = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<String?> _run(Future<User> Function() action) async {
    _isBusy = true;
    notifyListeners();
    try {
      _currentUser = await action();
      _status = AuthStatus.authenticated;
      return null;
    } on AppException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Auth error: $e');
      return 'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.';
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
