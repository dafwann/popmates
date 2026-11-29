import 'package:intl/intl.dart';

/// Date / time utilities.
/// All stored times are UTC (timestamptz); display converts to local.
class AppDateUtils {
  AppDateUtils._();

  static final _dateFmt = DateFormat('d MMM yyyy');
  static final _timeFmt = DateFormat('HH:mm');
  static final _dateTimeFmt = DateFormat('d MMM yyyy, HH:mm');

  /// Format a UTC [DateTime] to local date string, e.g. "5 Nov 2026".
  static String formatDate(DateTime utc) => _dateFmt.format(utc.toLocal());

  /// Format a UTC [DateTime] to local time string, e.g. "19:30".
  static String formatTime(DateTime utc) => _timeFmt.format(utc.toLocal());

  /// Format a UTC [DateTime] to local date+time string.
  static String formatDateTime(DateTime utc) =>
      _dateTimeFmt.format(utc.toLocal());

  /// Combine a local [date] (DatePicker result) with a local [time]
  /// (TimePicker result) into a UTC [DateTime] for storage.
  static DateTime combineLocalToUtc(DateTime date, DateTime time) {
    final local = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    return local.toUtc();
  }

  /// Whether [utc] is in the past relative to now (uses device clock as hint;
  /// server is authoritative for Finish).
  static bool isPast(DateTime utc) => utc.isBefore(DateTime.now().toUtc());
}
