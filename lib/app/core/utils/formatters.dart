import 'package:intl/intl.dart';

class Formatters {
  static final DateFormat date = DateFormat('dd MMM yyyy');
  static final DateFormat dateShort = DateFormat('dd MMM');
  static final DateFormat monthYear = DateFormat('MMMM yyyy');
  static final DateFormat monthKey = DateFormat('yyyy-MM');
  static final DateFormat dayKey = DateFormat('yyyy-MM-dd');
  static final DateFormat time = DateFormat('hh:mm a');
  static final DateFormat dateTime = DateFormat('dd MMM yyyy, hh:mm a');

  static String displayTime(String? value) {
    if (value == null || value.trim().isEmpty) return '--:--';
    final v = value.trim();
    // If already has AM/PM, normalize formatting
    final ampm = RegExp(r'^(\d{1,2}):(\d{2})\s*([AaPp][Mm])$').firstMatch(v);
    if (ampm != null) {
      var h = int.tryParse(ampm.group(1)!) ?? 0;
      final m = int.tryParse(ampm.group(2)!) ?? 0;
      final period = ampm.group(3)!.toUpperCase();
      if (h == 0) h = 12;
      if (h > 12) h = h % 12 == 0 ? 12 : h % 12;
      final dt = DateTime(2000, 1, 1, period == 'PM' ? (h == 12 ? 12 : h + 12) : (h == 12 ? 0 : h), m);
      return time.format(dt);
    }
    final parts = v.split(':');
    if (parts.length < 2) return v;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1].replaceAll(RegExp(r'[^0-9]'), ''));
    if (h == null || m == null) return v;
    final dt = DateTime(2000, 1, 1, h, m);
    return time.format(dt);
  }

  static String money(num value, {String currency = 'AED'}) {
    return '$currency ${value.toStringAsFixed(2)}';
  }

  static String hours(double value) {
    final h = value.floor();
    final m = ((value - h) * 60).round();
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  static String hoursDecimal(double value) => '${value.toStringAsFixed(2)} h';

  static String hmFromMinutes(int minutes) {
    final sign = minutes < 0 ? '-' : '';
    final abs = minutes.abs();
    final h = abs ~/ 60;
    final m = abs % 60;
    if (h == 0) return '$sign${m}m';
    if (m == 0) return '$sign${h}h';
    return '$sign${h}h ${m}m';
  }
}
