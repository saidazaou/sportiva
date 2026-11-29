import 'package:intl/intl.dart';

abstract final class Fmt {
  static String duration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  static String minutesLabel(int seconds) {
    if (seconds < 60) return '$seconds s';
    final minutes = (seconds / 60).round();
    return '$minutes min';
  }

  static String date(DateTime d) => DateFormat('d MMM yyyy', 'it').format(d);
  static String dateShort(DateTime d) => DateFormat('d MMM', 'it').format(d);
  static String time(DateTime d) => DateFormat('HH:mm', 'it').format(d);
  static String weekdayShort(DateTime d) => DateFormat('E', 'it').format(d);
  static String monthYear(DateTime d) {
    final s = DateFormat('MMMM yyyy', 'it').format(d);
    return s[0].toUpperCase() + s.substring(1);
  }

  static String relativeDay(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Oggi, ${time(d)}';
    if (diff == 1) return 'Ieri, ${time(d)}';
    if (diff < 7) return '$diff giorni fa';
    return dateShort(d);
  }

  static String greeting([DateTime? at]) {
    final h = (at ?? DateTime.now()).hour;
    if (h < 12) return 'Buongiorno';
    if (h < 18) return 'Buon pomeriggio';
    return 'Buonasera';
  }
}
