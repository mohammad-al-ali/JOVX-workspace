import 'package:jovx_flutter_clean/features/get_card/domain/get_card_contact.dart';
import 'package:jovx_flutter_clean/features/points_banner/domain/points_banner.dart';

class FakePointsBannerRepository implements PointsBannerRepository {
  FakePointsBannerRepository({this.banner, this.failure});

  PointsBanner? banner;
  Object? failure;
  int loads = 0;

  @override
  Future<PointsBanner?> load() async {
    loads++;
    final f = failure;
    if (f != null) throw f;
    return banner;
  }
}

class FakeCardContact implements CardContactRepository {
  FakeCardContact(this.phone);

  final String? phone;

  @override
  Future<String?> whatsappPhone() async => phone;
}

const sampleBanner = PointsBanner(title: 'عرض الشهر', text: 'نص البانر');
