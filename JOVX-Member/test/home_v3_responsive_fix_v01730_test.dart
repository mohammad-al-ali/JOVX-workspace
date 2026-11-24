import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Home V3 membership ring and SYP layout stay responsive', () {
    final widgets = File('lib/features/home/presentation/home_v3_widgets.dart')
        .readAsStringSync();

    expect(widgets, contains('fit: BoxFit.scaleDown'));
    expect(widgets, contains('MediaQuery.textScalerOf(context).scale(14) > 21'));
    expect(widgets, contains('textDirection: TextDirection.ltr'));
    expect(widgets, contains('JovxCurrency.formatSyp(totalSavings)'));
  });
}

