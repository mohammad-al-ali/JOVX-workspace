/// Calendar dates in the same Syria (UTC+3) reporting zone as grocery registers.
/// UTC DateTime values below represent wall-clock dates, not instants.
abstract final class AdminWeek {
  static const offset = Duration(hours: 3);

  static DateTime? localDateTime(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw.toUtc().add(offset);
    final text = raw.toString().trim();
    if (text.isEmpty) return null;
    // A date-only field is already a business calendar date.
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) {
      return DateTime.tryParse('${text}T00:00:00Z');
    }
    final hasZone = RegExp(
      r'(Z|[+-]\d{2}:?\d{2})$',
      caseSensitive: false,
    ).hasMatch(text);
    final value = DateTime.tryParse(hasZone ? text : '${text}Z');
    return value?.toUtc().add(offset);
  }

  static DateTime? recordTime(Map<String, dynamic> row, List<String> fields) {
    for (final field in fields) {
      final time = localDateTime(row[field]);
      if (time != null) return time;
    }
    return null;
  }

  static DateTime start(DateTime businessTime) {
    final day = DateTime.utc(
      businessTime.year,
      businessTime.month,
      businessTime.day,
    );
    return day.subtract(Duration(days: (day.weekday - DateTime.saturday) % 7));
  }

  static DateTime current([DateTime? now]) =>
      start((now ?? DateTime.now()).toUtc().add(offset));
  static String date(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
  static String range(DateTime start) =>
      'السبت ${date(start)} — الجمعة ${date(start.add(const Duration(days: 6)))}';
}

class AdminWeekGroup {
  final DateTime? start;
  final List<int> indices;
  const AdminWeekGroup(this.start, this.indices);
  String get id => start == null ? 'undated' : AdminWeek.date(start!);
}

/// Keep every supplied record, including undated entries. Never mutate input.
List<AdminWeekGroup> groupAdminWeeks(
  List<Map<String, dynamic>> rows, {
  List<String> dateFields = const ['created_at'],
}) {
  final times = [for (final row in rows) AdminWeek.recordTime(row, dateFields)];
  final indices = List<int>.generate(rows.length, (index) => index);
  indices.sort((a, b) {
    final left = times[a], right = times[b];
    if (left == null) return right == null ? a.compareTo(b) : 1;
    if (right == null) return -1;
    final order = right.compareTo(left);
    return order == 0 ? a.compareTo(b) : order;
  });
  final groups = <DateTime?, List<int>>{};
  for (final index in indices) {
    final time = times[index];
    (groups[time == null ? null : AdminWeek.start(time)] ??= []).add(index);
  }
  return [
    for (final entry in groups.entries) AdminWeekGroup(entry.key, entry.value),
  ];
}
