import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/appointment.dart';
import '../../services/appointment_service.dart';
import '../../services/auth_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/date_format.dart';
import 'list_loader.dart';
import 'pickers.dart';

/// Özellik 7: Seçilen günün (varsayılan bugün) onaylanmış randevularını
/// saat sırasıyla gösteren ajanda.
class TodayTab extends StatefulWidget {
  const TodayTab({super.key});

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab>
    with ListLoader<TodayTab, Appointment> {
  DateTime _day = _dateOnly(DateTime.now());

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool get _isToday => _day == _dateOnly(DateTime.now());

  @override
  Future<List<Appointment>> fetchItems() async {
    final user = context.read<AuthProvider>().currentUser;
    final all = await context
        .read<AppointmentService>()
        .getAcademicAppointmentsForDay(user, _day);
    // Servis her durumu döndürür (saat sırasıyla); ajandada yalnızca
    // onaylananlar gösterilir.
    return all.where((a) => a.status == AppointmentStatus.approved).toList();
  }

  void _show(DateTime day) {
    _day = _dateOnly(day);
    restart();
  }

  /// Gün eklerken `Duration` yerine takvim hesabı kullanılır (yaz saati
  /// uygulanan bölgelerde de doğru günü verir).
  void _shift(int days) =>
      _show(DateTime(_day.year, _day.month, _day.day + days));

  Future<void> _chooseDay() async {
    final now = DateTime.now();
    final first = DateTime(now.year - 2);
    final last = DateTime(now.year + 2);
    final picked = await pickDate(
      context,
      initial: _day.isBefore(first) || _day.isAfter(last) ? now : _day,
      first: first,
      last: last,
    );
    if (picked != null && mounted) _show(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildDayBar(),
        Expanded(
          child: buildList(
            emptyMessage: 'Bu gün için onaylanmış randevu yok.',
            emptyIcon: Icons.event_busy_outlined,
            itemBuilder: _buildAppointment,
          ),
        ),
      ],
    );
  }

  Widget _buildDayBar() {
    return Material(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            IconButton(
              key: const Key('previous_day'),
              tooltip: 'Önceki gün',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => _shift(-1),
            ),
            Expanded(
              child: TextButton.icon(
                key: const Key('choose_day'),
                onPressed: _chooseDay,
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(
                  _isToday
                      ? 'Bugün, ${DateFormatter.date(_day)}'
                      : DateFormatter.date(_day),
                  style: AppTextStyles.subtitle,
                ),
              ),
            ),
            IconButton(
              key: const Key('next_day'),
              tooltip: 'Sonraki gün',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => _shift(1),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppointment(Appointment a) {
    return Card(
      key: Key('agenda_${a.id}'),
      child: ListTile(
        leading: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              DateFormatter.time(a.startTime!),
              style: AppTextStyles.subtitle.copyWith(
                color: AppColors.academic,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(DateFormatter.time(a.endTime!), style: AppTextStyles.caption),
          ],
        ),
        title: Text(a.studentName ?? 'Öğrenci', style: AppTextStyles.subtitle),
        subtitle: Text(
          [a.topic, if (a.location != null) a.location!].join('\n'),
        ),
      ),
    );
  }
}
