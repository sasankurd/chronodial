import 'package:hijri/hijri_calendar.dart';

import 'l10n.dart';

/// Hijri (Umm al-Qura) date in the current language, e.g. "29 Jumada al-Akhirah 1448 AH".
String hijriDate(DateTime date) {
  final h = HijriCalendar.fromDate(date);
  final months = L.list('hijriMonths');
  final month = (h.hMonth >= 1 && h.hMonth <= months.length) ? months[h.hMonth - 1] : '${h.hMonth}';
  return L.t('hijriFormat', {'d': h.hDay, 'm': month, 'y': h.hYear});
}
