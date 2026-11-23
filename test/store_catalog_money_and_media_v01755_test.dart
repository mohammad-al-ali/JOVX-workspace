import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jovx_flutter_clean/core/storage/jovx_disk_image_cache.dart';
import 'package:jovx_flutter_clean/features/store/data/store_local_storage.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_models.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_widgets.dart';

void main() {
  group('store catalog whole-SYP and media contract', () {
    test('renders catalog prices without legacy division by 100', () {
      expect(storeMoney(240000), '240,000 ل.س');
      expect(storeMoney(204000), '204,000 ل.س');
      expect(storeMoney(36000), '36,000 ل.س');
    });

    test('maps the live catalog primary image fields', () {
      const url =
          'https://example.supabase.co/storage/v1/object/public/store-products/mixed-nuts.png';
      final product = StoreProduct.fromJson({
        'id': 'farhan-mixed-nuts-1kg',
        'name': 'مكسرات مشكلة – 1 كغ',
        'price': 240000,
        'memberPrice': 204000,
        'stock': 9999,
        'status': 'published',
        'primaryImage': url,
        'primaryThumb': url,
        'images': [
          {'id': 'image-1', 'url': url, 'thumbUrl': url, 'primary': true},
        ],
      });

      expect(product.primaryImage, url);
      expect(product.primaryThumb, url);
      expect(product.images.single.url, url);
      expect(product.memberSaving, 36000);
    });

    test('Farhan live-shaped JSON skips empty primary fields', () {
      const url =
          'https://mxtyrcxofcswcrfcjvaf.supabase.co/storage/v1/object/public/store-products/farhan-mixed-nuts-1kg.png';
      final product = StoreProduct.fromJson({
        'id': 'farhan-mixed-nuts-1kg',
        'backend_id': 'bd77fbcd-807e-4453-a106-a21a2df06a94',
        'sellerId': 'cc2cb1a0-b4b3-4f40-a57f-1bd6bf2ee4a9',
        'seller': 'محمصة فرحان',
        'sellerType': 'partner',
        'partnerId': '51be2a8c-6f63-47c4-90c3-73bd5893aa6b',
        'name': 'مكسرات مشكلة – 1 كغ',
        'category': 'مكسرات',
        'description': '',
        'icon': 'inventory_2',
        'brand': 'محمصة فرحان',
        'specs': <String, dynamic>{},
        'price': 240000,
        'memberPrice': 204000,
        'stock': 9999,
        'status': 'published',
        'fulfillment': 'both',
        'deliveryFee': 0,
        'etaMinutes': 15,
        'featured': false,
        'exclusive': false,
        'offerActive': false,
        'images': [
          {
            'id': 'farhan-primary-image',
            'url': url,
            'thumbUrl': '',
            'alt': 'مكسرات مشكلة – 1 كغ',
            'primary': true,
            'sort': 0,
            'width': 1254,
            'height': 1254,
            'sizeBytes': 3156228,
            'mimeType': 'image/png',
          },
        ],
        'primaryImage': '',
        'primaryThumb': '',
        'sellerDeliveryEnabled': true,
        'sellerPickupEnabled': true,
      });

      expect(product.primaryImage, url);
      expect(product.primaryThumb, url);
      expect(product.price, 240000);
      expect(product.memberPrice, 204000);
      expect(product.memberSaving, 36000);
    });

    test('falls back to the first image when primary fields are absent', () {
      const url = 'https://example.com/product.png';
      final product = StoreProduct.fromJson({
        'id': 'p1',
        'price': 1,
        'stock': 1,
        'status': 'published',
        'images': [
          {'id': 'image-1', 'url': url, 'primary': true},
        ],
      });

      expect(product.primaryImage, url);
      expect(product.primaryThumb, url);
    });

    test('catalog disk JSON round-trip retains recovered media', () {
      const url = 'https://example.com/cached-product.webp';
      final original = StoreProduct.fromJson({
        'id': 'cached-product',
        'price': 240000,
        'memberPrice': 204000,
        'stock': 1,
        'status': 'published',
        'primaryImage': '',
        'primaryThumb': '',
        'images': [
          {'id': 'image-1', 'url': url, 'thumbUrl': '', 'primary': true},
        ],
      });
      final restored = StoreProduct.fromJson(original.toJson());

      expect(restored.primaryImage, url);
      expect(restored.primaryThumb, url);
      expect(restored.images.single.url, url);
    });

    test('persisted catalog retains Farhan media after app restart', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      const url =
          'https://mxtyrcxofcswcrfcjvaf.supabase.co/storage/v1/object/public/store-products/farhan-mixed-nuts-1kg.png';
      final product = StoreProduct.fromJson({
        'id': 'farhan-mixed-nuts-1kg',
        'backend_id': 'bd77fbcd-807e-4453-a106-a21a2df06a94',
        'name': 'مكسرات مشكلة – 1 كغ',
        'price': 240000,
        'memberPrice': 204000,
        'stock': 9999,
        'status': 'published',
        'primaryImage': '',
        'primaryThumb': '',
        'images': const [
          {
            'id': 'farhan-primary-image',
            'url': url,
            'thumbUrl': '',
            'primary': true,
            'sort': 0,
          },
        ],
      });
      final storage = StoreLocalStorage();

      expect(await storage.saveCatalog([product]), isTrue);
      final restored = (await storage.loadCatalog())!.products.single;

      expect(restored.primaryImage, url);
      expect(restored.primaryThumb, url);
      expect(restored.memberSaving, 36000);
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
