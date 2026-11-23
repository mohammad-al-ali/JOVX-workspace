import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_week.dart';

void main() {
  test('Syria Friday midnight switches to Saturday and offsets stay adjacent', () {
    expect(jovxWeekStart(DateTime.parse('2026-10-02T20:59:59Z')), DateTime.utc(2026, 9, 26));
    expect(jovxWeekStart(DateTime.parse('2026-10-02T21:00:00Z')), DateTime.utc(2026, 10, 3));
    for (var day = 3; day <= 9; day++) {
      final instant = DateTime.utc(2026, 10, day, 12);
      expect(jovxWeekStart(instant), DateTime.utc(2026, 10, 3));
      expect(jovxWeekStart(instant, offset: 1), DateTime.utc(2026, 9, 26));
    }
    expect(jovxWeekStart(DateTime.utc(2027, 1, 1)), DateTime.utc(2026, 12, 26));
  });
}
