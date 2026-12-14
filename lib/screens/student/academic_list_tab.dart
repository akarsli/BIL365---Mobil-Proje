import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user.dart';
import '../../services/auth_provider.dart';
import '../../services/exceptions.dart';
import '../../services/time_slot_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_indicator.dart';
import 'academic_slots_screen.dart';

/// Özellik 3 (1. adım): Sistemdeki öğretim üyelerini listeler.
/// Her hocanın yanında kaç boş zaman dilimi olduğu gösterilir; hocaya
/// dokunulunca o hocanın yalnızca boş dilimleri açılır.
class AcademicListTab extends StatefulWidget {
  const AcademicListTab({super.key});

  @override
  State<AcademicListTab> createState() => _AcademicListTabState();
}

class _AcademicListTabState extends State<AcademicListTab> {
  final _searchController = TextEditingController();

  List<User> _academics = [];

  /// academicId -> boş dilim sayısı
  Map<int, int> _freeCounts = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Yenileme / tekrar dene: önce yükleniyor durumuna geçer.
  Future<void> _load() {
    setState(() {
      // Liste zaten doluysa yenilerken ekranı boşaltma.
      _loading = _academics.isEmpty;
      _error = null;
    });
    return _fetch();
  }

  /// İlk açılışta initState'ten setState çağırmadan veri çeker.
  Future<void> _fetch() async {
    final auth = context.read<AuthProvider>();
    final slotService = context.read<TimeSlotService>();
    try {
      final academics = await auth.service.getAcademics();
      final slots =
          await slotService.getAvailableSlots(currentUser: auth.currentUser);
      final counts = <int, int>{};
      for (final s in slots) {
        counts[s.academicId] = (counts[s.academicId] ?? 0) + 1;
      }
      if (!mounted) return;
      setState(() {
        _academics = academics;
        _freeCounts = counts;
        _loading = false;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Öğretim üyeleri yüklenemedi.';
        _loading = false;
      });
    }
  }

  List<User> get _filtered {
    final q = _searchController.text.trim().toLowerCase();
    if (q.isEmpty) return _academics;
    return _academics
        .where((a) =>
            a.fullName.toLowerCase().contains(q) ||
            (a.department?.toLowerCase().contains(q) ?? false))
        .toList();
  }

  Future<void> _openAcademic(User academic) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AcademicSlotsScreen(academic: academic),
      ),
    );
    // Randevu alındıysa boş dilim sayıları değişmiştir.
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const LoadingIndicator(message: 'Öğretim üyeleri yükleniyor...');
    }
    if (_error != null) {
      return _ErrorView(message: _error!, onRetry: _load);
    }
    if (_academics.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 120),
            EmptyState(
              message: 'Sistemde henüz kayıtlı öğretim üyesi yok.',
              icon: Icons.school_outlined,
            ),
          ],
        ),
      );
    }

    final list = _filtered;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            key: const Key('academic_search'),
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Hoca adı veya bölüm ara',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Temizle',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    ),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: list.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 80),
                      EmptyState(
                        message: 'Aramanızla eşleşen öğretim üyesi yok.',
                        icon: Icons.search_off,
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final a = list[i];
                      return _AcademicCard(
                        academic: a,
                        freeCount: _freeCounts[a.id] ?? 0,
                        onTap: () => _openAcademic(a),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _AcademicCard extends StatelessWidget {
  const _AcademicCard({
    required this.academic,
    required this.freeCount,
    required this.onTap,
  });

  final User academic;
  final int freeCount;
  final VoidCallback onTap;

  String get _initials {
    final parts = academic.fullName
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    final first = parts.first[0];
    final last = parts.length > 1 ? parts.last[0] : '';
    return (first + last).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final hasFree = freeCount > 0;
    return Card(
      key: Key('academic_${academic.id}'),
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.academic.withValues(alpha: 0.12),
                child: Text(
                  _initials,
                  style: const TextStyle(
                    color: AppColors.academic,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(academic.fullName, style: AppTextStyles.subtitle),
                    const SizedBox(height: 2),
                    Text(
                      academic.department ?? academic.email,
                      style: AppTextStyles.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (hasFree ? AppColors.success : AppColors.textSecondary)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  hasFree ? '$freeCount boş saat' : 'Boş saat yok',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color:
                        hasFree ? AppColors.success : AppColors.textSecondary,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yükleme hatasında gösterilen, tekrar denemeli görünüm.
class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 56, color: AppColors.error),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Tekrar dene'),
            ),
          ],
        ),
      ),
    );
  }
}
