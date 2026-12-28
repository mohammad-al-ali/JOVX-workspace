import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_scanner/jovx_scanner.dart';

void main() {
  test('takes the first code the caller accepts, trimmed', () {
    final asked = <String>[];
    final taken = firstTakenCode([null, '  ', ' other ', ' CARD-1 ', 'CARD-2'], (
      code,
    ) {
      asked.add(code);
      return code.startsWith('CARD');
    });

    expect(taken, 'CARD-1');
    expect(asked, ['other', 'CARD-1']);
  });

  test('takes nothing when no code passes', () {
    expect(firstTakenCode(['a', 'b'], (_) => false), isNull);
  });
}
