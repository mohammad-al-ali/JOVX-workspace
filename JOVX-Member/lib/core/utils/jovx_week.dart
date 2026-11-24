/// Calendar week in Syria: Saturday through Friday (UTC+03:00).
/// Returned UTC date represents the local calendar date, not an instant.
DateTime jovxWeekStart(DateTime timestamp, {int offset = 0}) {
  final local = timestamp.toUtc().add(const Duration(hours: 3));
  final day = DateTime.utc(local.year, local.month, local.day);
  return day.subtract(Duration(
    days: (day.weekday - DateTime.saturday + 7) % 7 + offset * 7,
  ));
}
