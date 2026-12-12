import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../screens/common/profile_screen.dart';
import '../services/auth_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Panelde alt menüdeki bir sekme.
class HomeTab {
  const HomeTab({
    required this.label,
    required this.icon,
    required this.body,
  });

  final String label;
  final IconData icon;
  final Widget body;
}

/// Öğrenci ve Akademisyen panellerinin ortak iskeleti: üst bar (profil
/// düğmesiyle), karşılama kartı ve alt gezinme menüsü.
class RoleHomeScaffold extends StatefulWidget {
  const RoleHomeScaffold({
    super.key,
    this.title,
    required this.accentColor,
    required this.tabs,
  });

  /// Üst bar başlığı; null ise başlık gösterilmez.
  final String? title;
  final Color accentColor;
  final List<HomeTab> tabs;

  @override
  State<RoleHomeScaffold> createState() => _RoleHomeScaffoldState();
}

class _RoleHomeScaffoldState extends State<RoleHomeScaffold> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser!;

    return Scaffold(
      appBar: AppBar(
        title: widget.title == null ? null : Text(widget.title!),
        backgroundColor: widget.accentColor,
        actions: [
          IconButton(
            key: const Key('profile_button'),
            tooltip: 'Profil',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: widget.accentColor,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Merhaba, ${user.fullName}',
                  style: AppTextStyles.title.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  user.role.label,
                  style: AppTextStyles.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: widget.tabs[_index].body),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        indicatorColor: widget.accentColor.withValues(alpha: 0.15),
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final tab in widget.tabs)
            NavigationDestination(icon: Icon(tab.icon), label: tab.label),
        ],
      ),
    );
  }
}

/// Henüz yazılmamış sekmeler için geçici içerik.
class PlaceholderTab extends StatelessWidget {
  const PlaceholderTab({super.key, required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: AppColors.textSecondary),
            const SizedBox(height: 12),
            Text(title, style: AppTextStyles.subtitle),
            const SizedBox(height: 4),
            const Text('Bu bölüm geliştirme aşamasında.',
                style: AppTextStyles.caption),
          ],
        ),
      ),
    );
  }
}
