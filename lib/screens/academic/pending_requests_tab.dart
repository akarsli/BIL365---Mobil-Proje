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
import 'confirm_dialog.dart';
import 'list_loader.dart';

/// Özellik 5: Onay bekleyen randevu taleplerini görüşme konusuyla listeler,
/// onaylama ve reddetme işlemlerini yapar.
///
/// Reddedilen randevu dilimi meşgul etmez (veritabanındaki tekil indeks
/// yalnızca `pending`/`approved` kayıtları sayar), yani dilim kendiliğinden
/// yeniden boşa çıkar.
class PendingRequestsTab extends StatefulWidget {
  const PendingRequestsTab({super.key});

  @override
  State<PendingRequestsTab> createState() => _PendingRequestsTabState();
}

class _PendingRequestsTabState extends State<PendingRequestsTab>
    with ListLoader<PendingRequestsTab, Appointment> {
  /// İşlemi süren randevular; çift dokunmayı engellemek için.
  final Set<int> _busy = {};

  @override
  Future<List<Appointment>> fetchItems() {
    final user = context.read<AuthProvider>().currentUser;
    return context.read<AppointmentService>().getPendingForAcademic(user);
  }

  Future<void> _decide(Appointment appointment, {required bool approve}) async {
    final id = appointment.id!;
    if (_busy.contains(id)) return;

    if (!approve) {
      final confirmed = await confirmAction(
        context,
        title: 'Talep reddedilsin mi?',
        message: '${appointment.studentName} adlı öğrencinin talebi '
            'reddedilecek. Bu işlem geri alınamaz.',
        confirmLabel: 'Reddet',
        confirmKey: const Key('confirm_reject'),
      );
      if (!confirmed || !mounted) return;
    }

    final service = context.read<AppointmentService>();
    final user = context.read<AuthProvider>().currentUser;
    setState(() => _busy.add(id));
    try {
      if (approve) {
        await service.approve(currentUser: user, appointmentId: id);
      } else {
        await service.reject(currentUser: user, appointmentId: id);
      }
      if (mounted) {
        showAppSnackBar(
          context,
          approve
              ? 'Randevu onaylandı.'
              : 'Talep reddedildi, zaman dilimi tekrar boşta.',
        );
      }
    } on AppException catch (e) {
      // Örn. öğrenci bu sırada randevuyu iptal ettiyse.
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    }
    if (!mounted) return;
    await reload();
    if (mounted) setState(() => _busy.remove(id));
  }

  @override
  Widget build(BuildContext context) {
    return buildList(
      emptyMessage: 'Onay bekleyen randevu talebi yok.',
      emptyIcon: Icons.pending_actions_outlined,
      itemBuilder: _buildRequest,
    );
  }

  Widget _buildRequest(Appointment a) {
    final busy = _busy.contains(a.id);
    final isPast = a.endTime!.isBefore(DateTime.now());

    return Card(
      key: Key('request_${a.id}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(a.studentName ?? 'Öğrenci', style: AppTextStyles.subtitle),
            const SizedBox(height: 4),
            Text(
              [
                DateFormatter.range(a.startTime!, a.endTime!),
                if (a.location != null) a.location!,
                if (isPast) 'saati geçti',
              ].join(' · '),
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: 12),
            const Text('Görüşme konusu', style: AppTextStyles.caption),
            Text(a.topic, style: AppTextStyles.body),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: Key('reject_${a.id}'),
                    onPressed:
                        busy ? null : () => _decide(a, approve: false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                    ),
                    icon: const Icon(Icons.close),
                    label: const Text('Reddet'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    key: Key('approve_${a.id}'),
                    onPressed: busy ? null : () => _decide(a, approve: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                    ),
                    icon: const Icon(Icons.check),
                    label: const Text('Onayla'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
