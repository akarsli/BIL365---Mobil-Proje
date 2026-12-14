import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/time_slot.dart';
import '../../models/user.dart';
import '../../services/appointment_service.dart';
import '../../services/auth_provider.dart';
import '../../services/exceptions.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/date_format.dart';
import '../../utils/snackbar.dart';
import '../../widgets/primary_button.dart';

/// Randevu formunun sonucu.
enum BookingResult {
  /// Randevu talebi oluşturuldu (durum: Onay Bekliyor).
  booked,

  /// Dilim, form açıkken başka bir öğrenci tarafından alındı.
  slotTaken,
}

/// Özellik 4: Seçilen boş dilim için görüşme konusunu alıp randevu
/// talebi oluşturan alt sayfayı açar.
///
/// Çakışma kontrolü: `AppointmentService.book`, veritabanındaki tekil
/// indeks sayesinde aynı dilime ikinci aktif randevuyu reddeder ve
/// [SlotUnavailableException] fırlatır. Kayıt eklendiği anda dilim
/// "dolu" sayılır ve diğer öğrencilerin listesinden düşer.
Future<BookingResult?> showBookAppointmentSheet(
  BuildContext context, {
  required TimeSlot slot,
  required User academic,
}) {
  return showModalBottomSheet<BookingResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => BookAppointmentSheet(slot: slot, academic: academic),
  );
}

class BookAppointmentSheet extends StatefulWidget {
  const BookAppointmentSheet({
    super.key,
    required this.slot,
    required this.academic,
  });

  final TimeSlot slot;
  final User academic;

  static const int maxTopicLength = 200;

  @override
  State<BookAppointmentSheet> createState() => _BookAppointmentSheetState();
}

class _BookAppointmentSheetState extends State<BookAppointmentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _topicController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _topicController.dispose();
    super.dispose();
  }

  String? _validateTopic(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Görüşme konusu boş bırakılamaz';
    if (text.length < 5) return 'Konuyu biraz daha açıklayın (en az 5 karakter)';
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final user = context.read<AuthProvider>().currentUser;
    final service = context.read<AppointmentService>();
    final navigator = Navigator.of(context);

    setState(() => _submitting = true);
    try {
      await service.book(
        currentUser: user,
        slotId: widget.slot.id!,
        topic: _topicController.text,
      );
      navigator.pop(BookingResult.booked);
    } on SlotUnavailableException {
      navigator.pop(BookingResult.slotTaken);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnackBar(context, e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnackBar(context, 'Randevu oluşturulamadı. Tekrar deneyin.',
          isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final slot = widget.slot;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Randevu Talebi', style: AppTextStyles.title),
            const SizedBox(height: 16),
            _InfoRow(
              icon: Icons.person_outline,
              text: widget.academic.fullName,
            ),
            _InfoRow(
              icon: Icons.event_outlined,
              text: DateFormatter.range(slot.startTime, slot.endTime),
            ),
            if (slot.location != null)
              _InfoRow(icon: Icons.place_outlined, text: slot.location!),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('appointment_topic'),
              controller: _topicController,
              autofocus: true,
              enabled: !_submitting,
              maxLines: 3,
              maxLength: BookAppointmentSheet.maxTopicLength,
              textCapitalization: TextCapitalization.sentences,
              validator: _validateTopic,
              decoration: const InputDecoration(
                labelText: 'Görüşme konusu',
                hintText: 'Örn: Final projesi veritabanı tasarımı hakkında',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            PrimaryButton(
              key: const Key('confirm_booking'),
              label: 'Randevu Talebi Gönder',
              icon: Icons.send_outlined,
              isLoading: _submitting,
              onPressed: _submit,
            ),
            const SizedBox(height: 8),
            const Text(
              'Talebiniz öğretim üyesi onaylayana kadar "Onay Bekliyor" '
              'olarak görünür. Bu süre içinde dilim diğer öğrencilere '
              'kapalıdır.',
              style: AppTextStyles.caption,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.student),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppTextStyles.body)),
        ],
      ),
    );
  }
}
