import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/points_banner/presentation/points_banner_controller.dart';

import 'points_banner_fakes.dart';

void main() {
  test('a visible banner is kept', () async {
    final c = PointsBannerController(
      FakePointsBannerRepository(banner: sampleBanner),
    );
    expect(c.banner, isNull);
    await c.load();
    expect(c.banner?.title, 'عرض الشهر');
  });

  test('no banner on the server leaves the place empty', () async {
    final c = PointsBannerController(FakePointsBannerRepository());
    await c.load();
    expect(c.banner, isNull);
  });

  test('an error leaves the place empty', () async {
    final c = PointsBannerController(
      FakePointsBannerRepository(failure: Exception('x')),
    );
    await c.load();
    expect(c.banner, isNull);
  });
}
