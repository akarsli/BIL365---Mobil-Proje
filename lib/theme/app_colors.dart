import 'package:flutter/material.dart';

import '../models/user.dart';

/// Uygulamanın ortak renk paleti. Tüm ekranlar renkleri buradan almalı.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF1E3A8A); // Lacivert
  static const Color primaryLight = Color(0xFF3B5BDB);
  static const Color secondary = Color(0xFF0D9488); // Teal
  static const Color background = Color(0xFFF5F7FB);
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color border = Color(0xFFD1D5DB);

  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFDC2626);
  static const Color info = Color(0xFF2563EB);

  /// Rol bazlı vurgu renkleri.
  static const Color student = Color(0xFF2563EB);
  static const Color academic = Color(0xFF7C3AED);
  static const Color admin = Color(0xFF334155);

  static Color forRole(UserRole role) => switch (role) {
    UserRole.student => student,
    UserRole.academic => academic,
    UserRole.admin => admin,
  };
}
