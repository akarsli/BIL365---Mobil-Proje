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

/// Öğrenci ve Akademisyen panellerinin ortak iskeleti: üst barda karşılama
/// ("Merhaba, …" ve rol) ile profil düğmesi, altta gezinme menüsü.
class RoleHomeScaffold extends StatefulWidget {
  const RoleHomeScaffold({
    super.key,
    required this.accentColor,
    required this.tabs,
  });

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
        backgroundColor: widget.accentColor,
        centerTitle: false,
        titleSpacing: 20,
        toolbarHeight: 72,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Merhaba, ${user.fullName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.title.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 2),
            Text(
              user.role.label,
              style: AppTextStyles.caption.copyWith(
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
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
      body: widget.tabs[_index].body,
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
