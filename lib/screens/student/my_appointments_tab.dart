import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/appointment.dart';
import '../../services/appointment_service.dart';
import '../../services/auth_provider.dart';
import '../../services/exceptions.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/date_format.dart';
import '../../utils/snackbar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/status_chip.dart';

/// Özellik 6: Öğrencinin aldığı tüm randevuları durumlarıyla
/// (Onay Bekliyor, Onaylandı, Reddedildi, İptal Edildi) listeler ve
/// aktif randevunun iptal edilmesini sağlar.
///
/// İptal edilen randevu `cancelled` durumuna geçer; veritabanındaki tekil
/// indeks yalnızca `pending`/`approved` kayıtları saydığı için ilgili
/// zaman dilimi diğer öğrenciler için hemen yeniden boşa çıkar.
class MyAppointmentsTab extends StatefulWidget {
  const MyAppointmentsTab({super.key});

  @override
  State<MyAppointmentsTab> createState() => _MyAppointmentsTabState();
}

/// Liste filtresi. `null` durum = tümü.
class _Filter {
  const _Filter(this.label, this.status);
  final String label;
  final AppointmentStatus? status;
}

const _filters = [
  _Filter('Tümü', null),
  _Filter('Bekliyor', AppointmentStatus.pending),
  _Filter('Onaylandı', AppointmentStatus.approved),
  _Filter('Reddedildi', AppointmentStatus.rejected),
  _Filter('İptal', AppointmentStatus.cancelled),
];

class _MyAppointmentsTabState extends State<MyAppointmentsTab> {
  List<Appointment> _all = [];
  bool _loading = true;
  String? _error;
  AppointmentStatus? _selected;

  /// İptal isteği sürerken ilgili kartın düğmesini kilitlemek için.
  final Set<int> _cancelling = {};

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  /// Yenileme / tekrar dene: önce yükleniyor durumuna geçer.
  Future<void> _load() {
    setState(() {
      _loading = _all.isEmpty;
      _error = null;
    });
    return _fetch();
  }

  /// İlk açılışta initState'ten setState çağırmadan veri çeker.
  Future<void> _fetch() async {
    final user = context.read<AuthProvider>().currentUser;
    final service = context.read<AppointmentService>();
    try {
      final list = await service.getMyAppointments(user);
      if (!mounted) return;
      setState(() {
        _all = list;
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
        _error = 'Randevular yüklenemedi.';
        _loading = false;
      });
    }
  }

  /// Yaklaşan aktif randevular üstte (en yakın önce), diğerleri altta
  /// (en yeni önce).
  List<Appointment> get _visible {
    final list = _selected == null
        ? [..._all]
        : _all.where((a) => a.status == _selected).toList();
    final now = DateTime.now();
    bool upcoming(Appointment a) =>
        a.status.blocksSlot && (a.endTime?.isAfter(now) ?? false);
    list.sort((a, b) {
      final ua = upcoming(a), ub = upcoming(b);
      if (ua != ub) return ua ? -1 : 1;
      final ta = a.startTime ?? a.createdAt;
      final tb = b.startTime ?? b.createdAt;
      return ua ? ta.compareTo(tb) : tb.compareTo(ta);
    });
    return list;
  }

  int _count(AppointmentStatus? s) =>
      s == null ? _all.length : _all.where((a) => a.status == s).length;

  bool _canCancel(Appointment a) =>
      a.status.blocksSlot &&
      (a.startTime?.isAfter(DateTime.now()) ?? true);

  Future<void> _cancel(Appointment appt) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Randevuyu İptal Et'),
        content: Text(
          '${appt.academicName ?? 'Öğretim üyesi'} ile '
          '${appt.startTime != null ? DateFormatter.dateTime(appt.startTime!) : ''} '
          'tarihli randevunuz iptal edilecek. Bu saat diğer öğrencilere '
          'açılacak. Emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            key: const Key('confirm_cancel'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('İptal Et',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final user = context.read<AuthProvider>().currentUser;
    final service = context.read<AppointmentService>();
    setState(() => _cancelling.add(appt.id!));
    try {
      await service.cancel(currentUser: user, appointmentId: appt.id!);
      if (!mounted) return;
      showAppSnackBar(context, 'Randevunuz iptal edildi.');
    } on AppException catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'Randevu iptal edilemedi.', isError: true);
    } finally {
      if (mounted) setState(() => _cancelling.remove(appt.id));
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const LoadingIndicator(message: 'Randevular yükleniyor...');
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

    final list = _visible;
    return Column(
      children: [
        SizedBox(
          height: 56,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            itemCount: _filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final f = _filters[i];
              return ChoiceChip(
                key: Key('filter_${f.status?.dbValue ?? 'all'}'),
                label: Text('${f.label} (${_count(f.status)})'),
                selected: _selected == f.status,
                onSelected: (_) => setState(() => _selected = f.status),
              );
            },
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: list.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 100),
                      EmptyState(
                        message: _all.isEmpty
                            ? 'Henüz randevunuz yok.\n"Boş Saatler" sekmesinden '
                                'bir öğretim üyesi seçerek randevu alabilirsiniz.'
                            : 'Bu durumda randevunuz yok.',
                        icon: Icons.bookmark_border,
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
                      return _AppointmentCard(
                        appointment: a,
                        canCancel: _canCancel(a),
                        isCancelling: _cancelling.contains(a.id),
                        onCancel: () => _cancel(a),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({
    required this.appointment,
    required this.canCancel,
    required this.isCancelling,
    required this.onCancel,
  });

  final Appointment appointment;
  final bool canCancel;
  final bool isCancelling;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final inactive = !a.status.blocksSlot;
    return Card(
      key: Key('appointment_${a.id}'),
      margin: EdgeInsets.zero,
      child: Opacity(
        opacity: inactive ? 0.75 : 1,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      a.academicName ?? 'Öğretim üyesi',
                      style: AppTextStyles.subtitle,
                    ),
                  ),
                  StatusChip(status: a.status),
                ],
              ),
              const SizedBox(height: 8),
              if (a.startTime != null && a.endTime != null)
                _line(Icons.event_outlined,
                    DateFormatter.range(a.startTime!, a.endTime!)),
              if (a.location != null) _line(Icons.place_outlined, a.location!),
              _line(Icons.chat_bubble_outline, a.topic),
              if (canCancel)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    key: Key('cancel_${a.id}'),
                    onPressed: isCancelling ? null : onCancel,
                    style: TextButton.styleFrom(
                        foregroundColor: AppColors.error),
                    icon: isCancelling
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.close, size: 18),
                    label: const Text('İptal Et'),
                  ),
                )
              else
                const SizedBox(height: 6),
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: AppTextStyles.body)),
          ],
        ),
      );
}
