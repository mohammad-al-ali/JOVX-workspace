import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_quantity_text.dart';

void main() {
  test('the name and the quantity are isolated from each other', () {
    expect(jovxQuantityText('كنزbfy', '2'), '\u2068كنزbfy\u2069 \u2066×2\u2069');
  });
}
