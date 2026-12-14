import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/time_slot.dart';
import '../../models/user.dart';
import '../../services/auth_provider.dart';
import '../../services/exceptions.dart';
import '../../services/time_slot_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/date_format.dart';
import '../../utils/snackbar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_indicator.dart';
import 'book_appointment_sheet.dart';

/// Özellik 3 (2. adım): Seçilen öğretim üyesinin yalnızca müsait (boş)
/// ofis saati dilimlerini gün gün gruplayarak gösterir.
///
/// Dolu, geçmiş ya da başka öğrencinin beklemede/onaylı randevusu olan
/// dilimler `TimeSlotService.getAvailableSlots` tarafından zaten elenir.
class AcademicSlotsScreen extends StatefulWidget {
  const AcademicSlotsScreen({super.key, required this.academic});

  final User academic;

  @override
  State<AcademicSlotsScreen> createState() => _AcademicSlotsScreenState();
}

class _AcademicSlotsScreenState extends State<AcademicSlotsScreen> {
  List<TimeSlot> _slots = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  /// Yenileme / tekrar dene: önce yükleniyor durumuna geçer.
  Future<void> _load() {
    setState(() {
      // Liste zaten doluysa yenilerken ekranı boşaltma.
      _loading = _slots.isEmpty;
      _error = null;
    });
    return _fetch();
  }

  /// İlk açılışta initState'ten setState çağırmadan veri çeker.
  Future<void> _fetch() async {
    final user = context.read<AuthProvider>().currentUser;
    final service = context.read<TimeSlotService>();
    try {
      final slots = await service.getAvailableSlots(
        currentUser: user,
        academicId: widget.academic.id,
      );
      if (!mounted) return;
      setState(() {
        _slots = slots;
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
        _error = 'Zaman dilimleri yüklenemedi.';
        _loading = false;
      });
    }
  }

  /// Dilimleri güne göre gruplar (liste zaten başlangıç saatine göre sıralı).
  Map<DateTime, List<TimeSlot>> get _byDay {
    final map = <DateTime, List<TimeSlot>>{};
    for (final s in _slots) {
      final day = DateTime(s.startTime.year, s.startTime.month, s.startTime.day);
      map.putIfAbsent(day, () => []).add(s);
    }
    return map;
  }

  String _dayLabel(DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = day.difference(today).inDays;
    final name = DateFormat('d MMMM EEEE', 'tr_TR').format(day);
    if (diff == 0) return 'Bugün · $name';
    if (diff == 1) return 'Yarın · $name';
    return name;
  }

  Future<void> _onSlotTap(TimeSlot slot) async {
    final result = await showBookAppointmentSheet(
      context,
      slot: slot,
      academic: widget.academic,
    );
    if (!mounted || result == null) return;

    switch (result) {
      case BookingResult.booked:
        showAppSnackBar(
          context,
          'Randevu talebiniz gönderildi. Durumunu "Randevularım" '
          'sekmesinden takip edebilirsiniz.',
        );
      case BookingResult.slotTaken:
        // Başka öğrenci bu dilimi az önce aldı: liste güncellenmeli.
        showAppSnackBar(
          context,
          const SlotUnavailableException().message,
          isError: true,
        );
    }
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.student,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.academic.fullName,
              style: AppTextStyles.title.copyWith(color: Colors.white),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              'Boş ofis saatleri',
              style: AppTextStyles.caption.copyWith(
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const LoadingIndicator(message: 'Boş saatler yükleniyor...');
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 56, color: AppColors.error),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Tekrar dene'),
              ),
            ],
          ),
        ),
      );
    }
    if (_slots.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 120),
            EmptyState(
              message: 'Bu öğretim üyesinin şu an boş ofis saati yok.\n'
                  'Daha sonra tekrar kontrol edin.',
              icon: Icons.event_busy_outlined,
            ),
          ],
        ),
      );
    }

    final groups = _byDay.entries.toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(
            'Randevu almak için bir saat seçin.',
            style: AppTextStyles.caption,
          ),
          for (final g in groups) ...[
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 8),
              child: Text(_dayLabel(g.key), style: AppTextStyles.subtitle),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final s in g.value)
                  _SlotChip(slot: s, onTap: () => _onSlotTap(s)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SlotChip extends StatelessWidget {
  const _SlotChip({required this.slot, required this.onTap});

  final TimeSlot slot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.student.withValues(alpha: 0.4)),
      ),
      child: InkWell(
        key: Key('slot_${slot.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${DateFormatter.time(slot.startTime)} - '
                '${DateFormatter.time(slot.endTime)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.student,
                ),
              ),
              if (slot.location != null) ...[
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.place_outlined,
                        size: 13, color: AppColors.textSecondary),
                    const SizedBox(width: 2),
                    Text(slot.location!, style: AppTextStyles.caption),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
