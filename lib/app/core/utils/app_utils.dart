import 'package:flutter/material.dart';

class AppUtils {
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime monthStart(DateTime d) => DateTime(d.year, d.month, 1);

  static DateTime monthEnd(DateTime d) => DateTime(d.year, d.month + 1, 0);

  static String dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String monthKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';

  static DateTime? parseDate(String? value) {
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  static TimeOfDay? parseTimeOfDay(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final v = value.trim();
    // Accept 12-hour format like "09:00 AM"
    final ampm = RegExp(r'^(\d{1,2}):(\d{2})\s*([AaPp][Mm])$').firstMatch(v);
    if (ampm != null) {
      var h = int.tryParse(ampm.group(1)!);
      final m = int.tryParse(ampm.group(2)!);
      final period = ampm.group(3)!.toUpperCase();
      if (h == null || m == null || h < 1 || h > 12 || m > 59) return null;
      if (period == 'AM') {
        if (h == 12) h = 0;
      } else {
        if (h != 12) h += 12;
      }
      return TimeOfDay(hour: h, minute: m);
    }
    // Accept 24-hour format like "09:00" or "9:00"
    final parts = v.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1].replaceAll(RegExp(r'[^0-9]'), ''));
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return null;
    return TimeOfDay(hour: h, minute: m);
  }

  static String timeOfDayToString(TimeOfDay t) {
    final dt = DateTime(2000, 1, 1, t.hour, t.minute);
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${h.toString().padLeft(2, '0')}:$m $period';
  }

  static DateTime combine(DateTime date, TimeOfDay time) {
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  static String weekdayName(DateTime d) {
    const names = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return names[d.weekday - 1];
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
