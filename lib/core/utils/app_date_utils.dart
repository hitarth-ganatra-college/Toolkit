import 'package:intl/intl.dart';

/// App-wide date/time utility helpers.
class AppDateUtils {
  AppDateUtils._();

  static final _dateFormatter = DateFormat('EEE, d MMM yyyy');
  static final _shortDateFormatter = DateFormat('d MMM');
  static final _timeFormatter = DateFormat('h:mm a');
  static final _isoDateFormatter = DateFormat('yyyy-MM-dd');
  static final _monthFormatter = DateFormat('MMMM yyyy');

  static String formatDate(DateTime d) => _dateFormatter.format(d);
  static String formatShortDate(DateTime d) => _shortDateFormatter.format(d);
  static String formatTime(DateTime d) => _timeFormatter.format(d);
  static String formatMonth(DateTime d) => _monthFormatter.format(d);
  static String toIsoDate(DateTime d) => _isoDateFormatter.format(d);

  /// "2:30 PM" from "14:30"
  static String formatTimeString(String hhmm) {
    final parts = hhmm.split(':');
    final dt = DateTime(2000, 1, 1, int.parse(parts[0]), int.parse(parts[1]));
    return _timeFormatter.format(dt);
  }

  static DateTime today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static DateTime startOfWeek(DateTime d) {
    // Week starts on Monday
    return DateTime(d.year, d.month, d.day)
        .subtract(Duration(days: d.weekday - 1));
  }

  static DateTime endOfWeek(DateTime d) =>
      startOfWeek(d).add(const Duration(days: 6));

  static DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month, 1);

  static DateTime endOfMonth(DateTime d) =>
      DateTime(d.year, d.month + 1, 0);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool isToday(DateTime d) => isSameDay(d, DateTime.now());
  static bool isTomorrow(DateTime d) =>
      isSameDay(d, DateTime.now().add(const Duration(days: 1)));
  static bool isYesterday(DateTime d) =>
      isSameDay(d, DateTime.now().subtract(const Duration(days: 1)));

  /// Returns a human-friendly relative label.
  static String relativeDayLabel(DateTime d) {
    if (isToday(d)) return 'Today';
    if (isTomorrow(d)) return 'Tomorrow';
    if (isYesterday(d)) return 'Yesterday';
    final diff = d.difference(today()).inDays;
    if (diff > 0 && diff < 7) return DateFormat('EEEE').format(d); // "Monday"
    return formatShortDate(d);
  }

  /// Returns days of week names (short).
  static const List<String> weekDayLabels = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'
  ];

  static const List<String> weekDayLabelsFull = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
  ];

  /// Greeting based on time of day.
  static String greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  /// Returns the 7-day strip starting from [startDay].
  static List<DateTime> weekStrip(DateTime startDay) {
    return List.generate(7, (i) => startDay.add(Duration(days: i)));
  }
}
