import 'package:intl/intl.dart';

class AppDateUtils {
  AppDateUtils._();

  static final _monthYear = DateFormat('MMMM yyyy');
  static final _dayMonth = DateFormat('dd MMM');
  static final _full = DateFormat('dd MMM yyyy');
  static final _time = DateFormat('hh:mm a');

  static String monthYear(DateTime date) => _monthYear.format(date);
  static String dayMonth(DateTime date) => _dayMonth.format(date);
  static String full(DateTime date) => _full.format(date);
  static String time(DateTime date) => _time.format(date);

  static String relative(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;

    if (diff == 0) return 'Today, ${time(date)}';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return '$diff days ago';
    return dayMonth(date);
  }

  static int monthsBetween(DateTime from, DateTime to) {
    return (to.year - from.year) * 12 + to.month - from.month;
  }

  static DateTime startOfMonth(DateTime date) =>
      DateTime(date.year, date.month);

  static DateTime endOfMonth(DateTime date) =>
      DateTime(date.year, date.month + 1, 0, 23, 59, 59);

  /// Last calendar day of the month (31 Aug, 30 Sep, 31 Oct, …).
  static DateTime lastDayOfMonth(DateTime date) =>
      DateTime(date.year, date.month + 1, 0);

  static String lastDayLabel(DateTime date) =>
      DateFormat('d MMM yyyy').format(lastDayOfMonth(date));

  static bool isMonthClosed(DateTime month, {DateTime? now}) {
    final today = now ?? DateTime.now();
    return today.isAfter(lastDayOfMonth(month));
  }
}
