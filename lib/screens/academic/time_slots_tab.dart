import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/time_slot.dart';
import '../../services/auth_provider.dart';
import '../../services/exceptions.dart';
import '../../services/time_slot_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/date_format.dart';
import '../../utils/snackbar.dart';
import 'add_time_slot_sheet.dart';
import 'confirm_dialog.dart';
import 'list_loader.dart';

/// Özellik 2: Öğretim üyesinin ofis saati dilimlerini ekleme, listeleme ve
/// hiç randevu talebi almamış olanları silme ekranı.
class TimeSlotsTab extends StatefulWidget {
  const TimeSlotsTab({super.key});

  @override
  State<TimeSlotsTab> createState() => _TimeSlotsTabState();
}

class _TimeSlotsTabState extends State<TimeSlotsTab>
    with ListLoader<TimeSlotsTab, TimeSlot> {
  @override
  Future<List<TimeSlot>> fetchItems() async {
    final user = context.read<AuthProvider>().currentUser;
    final slots = await context.read<TimeSlotService>().getMySlots(user);
    // Gelecektekiler üstte, saati geçmişler altta.
    return [
      ...slots.where((s) => !s.isPast),
      ...slots.where((s) => s.isPast),
    ];
  }

  Future<void> _add() async {
    final saved = await showAddTimeSlotSheet(context);
    if (!saved || !mounted) return;
    showAppSnackBar(context, 'Zaman dilimi eklendi.');
    await reload();
  }

  Future<void> _delete(TimeSlot slot) async {
    final confirmed = await confirmAction(
      context,
      title: 'Dilim silinsin mi?',
      message: DateFormatter.range(slot.startTime, slot.endTime),
      confirmLabel: 'Sil',
      confirmKey: const Key('confirm_delete'),
    );
    if (!confirmed || !mounted) return;

    try {
      await context.read<TimeSlotService>().deleteSlot(
            currentUser: context.read<AuthProvider>().currentUser,
            slotId: slot.id!,
          );
      if (mounted) showAppSnackBar(context, 'Zaman dilimi silindi.');
    } on AppException catch (e) {
      // Örn. ekran açıkken bir öğrenci bu dilime randevu aldıysa.
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    }
    if (mounted) await reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_slot_button'),
        onPressed: _add,
        backgroundColor: AppColors.academic,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Dilim Ekle'),
      ),
      body: buildList(
        emptyMessage: 'Henüz zaman dilimi eklemediniz.',
        emptyIcon: Icons.schedule_outlined,
        // Alttaki boşluk, son kartın butonun altında kalmaması için.
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        itemBuilder: _buildSlot,
      ),
    );
  }

  Widget _buildSlot(TimeSlot slot) {
    return Card(
      key: Key('slot_${slot.id}'),
      child: ListTile(
        title: Text(
          DateFormatter.date(slot.startTime),
          style: AppTextStyles.subtitle,
        ),
        subtitle: Text(
          [
            '${DateFormatter.time(slot.startTime)} - '
                '${DateFormatter.time(slot.endTime)}',
            if (slot.location != null) slot.location!,
            // Çöp kutusunun neden olmadığı anlaşılsın.
            if (slot.hasHistory && !slot.isBooked) 'randevu geçmişi var',
          ].join(' · '),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SlotBadge(slot: slot),
            if (!slot.hasHistory)
              IconButton(
                key: Key('delete_slot_${slot.id}'),
                tooltip: 'Sil',
                icon: const Icon(Icons.delete_outline, color: AppColors.error),
                onPressed: () => _delete(slot),
              ),
          ],
        ),
      ),
    );
  }
}

/// Dilimin durumunu gösteren küçük etiket: Dolu, Boş veya Geçmiş.
class _SlotBadge extends StatelessWidget {
  const _SlotBadge({required this.slot});

  final TimeSlot slot;

  @override
  Widget build(BuildContext context) {
    final (String label, Color color) = switch (slot) {
      TimeSlot(isPast: true) => ('Geçmiş', AppColors.textSecondary),
      TimeSlot(isBooked: true) => ('Dolu', AppColors.warning),
      _ => ('Boş', AppColors.success),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style:
            TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
