import 'package:intl/intl.dart';

/// Date helpers used across features. All day-granular logic works on
/// date-normalized ([dateOnly]) values — times are stripped so "same day"
/// comparisons behave across timezones/DST.

/// Strips the time component (local midnight).
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Alias used by the data layer: every `daily_logs.date` write and every
/// date-equality query must go through date normalization.
DateTime normalizeDate(DateTime d) => dateOnly(d);

/// Today, date-only (midnight local).
DateTime today() => dateOnly(DateTime.now());

/// True when [a] and [b] fall on the same calendar day.
bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Whole days from [a] to [b], both date-normalized. Can be negative.
int daysBetween(DateTime a, DateTime b) =>
    dateOnly(b).difference(dateOnly(a)).inDays;

/// Short day label, e.g. "Fri, Sep 26".
String formatDay(DateTime d) => DateFormat('EEE, MMM d').format(d);

/// Full date, e.g. "Friday, September 26, 2026".
String formatFullDate(DateTime d) => DateFormat('EEEE, MMMM d, yyyy').format(d);

/// Month label for calendar headers, e.g. "September 2026".
String formatMonth(DateTime d) => DateFormat('MMMM yyyy').format(d);
