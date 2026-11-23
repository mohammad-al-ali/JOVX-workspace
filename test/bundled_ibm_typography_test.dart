import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('both IBM families load all seven bundled weights without network', () async {
    for (final family in ['IBMPlexSansArabic', 'IBMPlexSans']) {
      final loader = FontLoader(family);
      for (final weight in [
        'Thin', 'ExtraLight', 'Light', 'Regular', 'Medium', 'SemiBold', 'Bold',
      ]) {
        final data = await rootBundle.load('assets/fonts/$family-$weight.ttf');
        // Validate the TrueType signature as well as asset availability.
        expect(data.getUint32(0), 0x00010000);
        loader.addFont(Future.value(data));
      }
      await loader.load();
    }
  });
}
