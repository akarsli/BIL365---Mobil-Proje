import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user.dart';
import '../services/auth_provider.dart';
import 'academic/academic_home_screen.dart';
import 'admin/admin_home_screen.dart';
import 'auth/login_screen.dart';
import 'common/splash_screen.dart';
import 'student/student_home_screen.dart';

/// Oturum durumuna ve kullanıcının rolüne göre doğru ekranı gösterir.
/// Giriş/çıkış yapıldığında otomatik olarak yeniden yönlendirir.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    switch (auth.status) {
      case AuthStatus.unknown:
        return const SplashScreen();
      case AuthStatus.unauthenticated:
        return const LoginScreen();
      case AuthStatus.authenticated:
        return switch (auth.currentUser!.role) {
          UserRole.student => const StudentHomeScreen(),
          UserRole.academic => const AcademicHomeScreen(),
          UserRole.admin => const AdminHomeScreen(),
        };
    }
  }
}
