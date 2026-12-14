import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_provider.dart';
import '../../services/exceptions.dart';
import '../../services/time_slot_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/date_format.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';
import 'pickers.dart';

/// Alttan açılan "yeni zaman dilimi" penceresini gösterir.
/// Dilim kaydedildiyse `true` döner.
Future<bool> showAddTimeSlotSheet(BuildContext context) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const AddTimeSlotSheet(),
  );
  return saved ?? false;
}

class AddTimeSlotSheet extends StatefulWidget {
  const AddTimeSlotSheet({super.key});

  @override
  State<AddTimeSlotSheet> createState() => _AddTimeSlotSheetState();
}

class _AddTimeSlotSheetState extends State<AddTimeSlotSheet> {
  final _location = TextEditingController();

  late DateTime _date;
  TimeOfDay _start = const TimeOfDay(hour: 10, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 10, minute: 30);

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _date = DateTime(now.year, now.month, now.day + 1); // yarın
  }

  @override
  void dispose() {
    _location.dispose();
    super.dispose();
  }

  DateTime _combine(TimeOfDay t) =>
      DateTime(_date.year, _date.month, _date.day, t.hour, t.minute);

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final picked = await pickDate(
      context,
      initial: _date,
      first: DateTime(now.year, now.month, now.day),
      last: DateTime(now.year + 1, now.month, now.day),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = picked;
      _error = null;
    });
  }

  Future<void> _chooseStart() async {
    final picked = await pickTime(context, _start);
    if (picked == null || !mounted) return;
    setState(() {
      // Başlangıç değişince süre korunur; gün sınırı aşılmaz.
      final length = _minutes(_end) - _minutes(_start);
      final end = (_minutes(picked) + (length > 0 ? length : 30))
          .clamp(0, 23 * 60 + 59);
      _start = picked;
      _end = TimeOfDay(hour: end ~/ 60, minute: end % 60);
      _error = null;
    });
  }

  Future<void> _chooseEnd() async {
    final picked = await pickTime(context, _end);
    if (picked == null || !mounted) return;
    setState(() {
      _end = picked;
      _error = null;
    });
  }

  static int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<TimeSlotService>().createSlot(
            currentUser: context.read<AuthProvider>().currentUser,
            start: _combine(_start),
            end: _combine(_end),
            location: _location.text,
          );
      if (mounted) Navigator.of(context).pop(true);
    } on AppException catch (e) {
      _fail(e.message);
    } catch (e) {
      debugPrint('Zaman dilimi eklenemedi: $e');
      _fail('Zaman dilimi eklenemedi.');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Klavye açılınca içerik onun üstüne kayar.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Yeni Zaman Dilimi', style: AppTextStyles.title),
            const SizedBox(height: 16),
            _PickerField(
              key: const Key('slot_date'),
              label: 'Tarih',
              value: DateFormatter.date(_date),
              icon: Icons.calendar_today_outlined,
              onTap: _chooseDate,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _PickerField(
                    key: const Key('slot_start'),
                    label: 'Başlangıç',
                    value: DateFormatter.time(_combine(_start)),
                    icon: Icons.schedule,
                    onTap: _chooseStart,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _PickerField(
                    key: const Key('slot_end'),
                    label: 'Bitiş',
                    value: DateFormatter.time(_combine(_end)),
                    icon: Icons.schedule,
                    onTap: _chooseEnd,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AppTextField(
              key: const Key('slot_location'),
              controller: _location,
              label: 'Konum (isteğe bağlı)',
              hint: 'Örn. B-204',
              prefixIcon: Icons.place_outlined,
            ),
            if (_error != null) ...[
              Text(_error!, style: const TextStyle(color: AppColors.error)),
              const SizedBox(height: 12),
            ],
            PrimaryButton(
              key: const Key('save_slot_button'),
              label: 'Kaydet',
              isLoading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}

/// Dokununca seçici açan, metin alanı görünümlü kutu.
class _PickerField extends StatelessWidget {
  const _PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
        child: Text(value, style: AppTextStyles.subtitle),
      ),
    );
  }
}
