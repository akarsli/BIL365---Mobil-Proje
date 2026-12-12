import 'package:intl/intl.dart';

/// Tarih/saat biçimlendirme yardımcıları (Türkçe gösterim).
class DateFormatter {
  DateFormatter._();

  static String date(DateTime d) => DateFormat('dd.MM.yyyy').format(d);
  static String time(DateTime d) => DateFormat('HH:mm').format(d);
  static String dateTime(DateTime d) => DateFormat('dd.MM.yyyy HH:mm').format(d);
  static String range(DateTime start, DateTime end) =>
      '${date(start)}  ${time(start)} - ${time(end)}';
}
