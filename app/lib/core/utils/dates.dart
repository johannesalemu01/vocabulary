import 'package:intl/intl.dart';

/// `yyyy-MM-dd` for a calendar date, ignoring the time of day.
String isoDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

/// Parses a `yyyy-MM-dd` string from the API as a local calendar date.
DateTime parseIsoDate(String value) {
  final parts = value.split('-').map(int.parse).toList();
  return DateTime(parts[0], parts[1], parts[2]);
}

DateTime dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

String formatLongDate(DateTime date) => DateFormat('EEEE, MMMM d').format(date);
String formatMonthYear(DateTime date) => DateFormat('MMMM y').format(date).toUpperCase();
String formatShortDate(DateTime date) => DateFormat('MMM d').format(date).toUpperCase();
String formatWeekdayShort(DateTime date) => DateFormat('EEE').format(date).toUpperCase();
