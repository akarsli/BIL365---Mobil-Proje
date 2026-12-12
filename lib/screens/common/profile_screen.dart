import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user.dart';
import '../../services/auth_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/date_format.dart';
import '../../widgets/primary_button.dart';

/// Profil bilgilerini gösterir ve çıkış yapmayı sağlar.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Çıkış Yap'),
        content: const Text('Oturumu kapatmak istediğinize emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            key: const Key('confirm_logout'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Çıkış Yap',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final navigator = Navigator.of(context);
    await context.read<AuthProvider>().logout();
    navigator.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) return const SizedBox.shrink();

    final accent = AppColors.forRole(user.role);
    final initials = user.fullName
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();

    return Scaffold(
      appBar: AppBar(title: const Text('Profil'), backgroundColor: accent),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: accent,
              child: Text(initials,
                  style: const TextStyle(
                      fontSize: 28,
                      color: Colors.white,
                      fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(height: 12),
          Center(child: Text(user.fullName, style: AppTextStyles.title)),
          const SizedBox(height: 6),
          Center(
            child: Chip(
              avatar: Icon(
                switch (user.role) {
                  UserRole.student => Icons.school_outlined,
                  UserRole.academic => Icons.person_outline,
                  UserRole.admin => Icons.admin_panel_settings_outlined,
                },
                size: 18,
                color: accent,
              ),
              label: Text(user.role.label),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _InfoTile(
                    icon: Icons.email_outlined,
                    label: 'E-posta',
                    value: user.email),
                _InfoTile(
                    icon: Icons.apartment_outlined,
                    label: 'Bölüm',
                    value: user.department ?? '-'),
                _InfoTile(
                    icon: Icons.calendar_today_outlined,
                    label: 'Kayıt tarihi',
                    value: DateFormatter.date(user.createdAt)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SecondaryButton(
            key: const Key('logout_button'),
            label: 'Çıkış Yap',
            icon: Icons.logout,
            onPressed: () => _confirmLogout(context),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.textSecondary),
      title: Text(label, style: AppTextStyles.caption),
      subtitle: Text(value, style: AppTextStyles.body),
    );
  }
}
