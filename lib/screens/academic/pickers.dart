import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Türkçe tarih/saat seçicileri.
///
/// Dil ayarı bilerek yalnızca bu pencerelere uygulanır: uygulamanın
/// tamamına uygulamak diğer ekranların davranışını da değiştirirdi.
Widget _turkish(BuildContext context, Widget? child) {
  return Localizations.override(
    context: context,
    locale: const Locale('tr', 'TR'),
    delegates: GlobalMaterialLocalizations.delegates,
    child: MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    ),
  );
}

Future<DateTime?> pickDate(
  BuildContext context, {
  required DateTime initial,
  required DateTime first,
  required DateTime last,
}) {
  return showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: first,
    lastDate: last,
    builder: _turkish,
  );
}

Future<TimeOfDay?> pickTime(BuildContext context, TimeOfDay initial) {
  return showTimePicker(
    context: context,
    initialTime: initial,
    builder: _turkish,
  );
}
