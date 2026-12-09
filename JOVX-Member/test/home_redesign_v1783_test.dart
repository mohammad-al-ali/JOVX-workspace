import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_redesign_widgets.dart';

void main() {
  test('daily message changes at Syria midnight, stable through the day', () {
    expect(
      homeDailyMessage(DateTime.utc(2026, 11, 9, 20, 59)),
      isNot(homeDailyMessage(DateTime.utc(2026, 11, 9, 21))),
    );
    expect(
      homeDailyMessage(DateTime.utc(2026, 11, 9, 21)),
      homeDailyMessage(DateTime.utc(2026, 11, 10, 16)),
    );
  });
}
