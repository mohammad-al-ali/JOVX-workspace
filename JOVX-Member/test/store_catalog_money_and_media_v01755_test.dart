import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/storage/jovx_disk_image_cache.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_widgets.dart';

void main() {
  group('store catalog whole-SYP and media contract', () {
    test('renders catalog prices without legacy division by 100', () {
      expect(storeMoney(240000), '240,000 ل.س');
      expect(storeMoney(204000), '204,000 ل.س');
      expect(storeMoney(36000), '36,000 ل.س');
    });

    test('Supabase transform preserves the public object and has fallback URL',
        () {
      const source =
          'https://mxtyrcxofcswcrfcjvaf.supabase.co/storage/v1/object/public/store-products/farhan-mixed-nuts-1kg.png';
      final optimized = JovxDiskImageCache.optimizedSupabaseUrl(
        source,
        width: 1080,
      );

      expect(optimized, contains('/storage/v1/render/image/public/'));
      expect(optimized, contains('store-products/farhan-mixed-nuts-1kg.png'));
      expect(optimized, contains('width=1080'));
      expect(
        JovxDiskImageCache.optimizedSupabaseUrl(source, width: 0),
        source,
      );
    });
  });
}
