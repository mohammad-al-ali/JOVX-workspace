import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/config/api_config.dart';
import '../../../core/network/api_providers.dart';
import '../domain/points_banner.dart';

/// The banner on `GET /api/v1/member/points-banner`. For a member and a family
/// member only: a visitor must not ask.
final class ApiPointsBannerRepository implements PointsBannerRepository {
  const ApiPointsBannerRepository({spring.JovxApi? api, String? baseUrl})
    : _injectedApi = api,
      _baseUrl = baseUrl;

  final spring.JovxApi? _injectedApi;
  final String? _baseUrl;

  @override
  Future<PointsBanner?> load() async {
    final spring.JovxApi client =
        _injectedApi ?? appContainer.read(jovxApiProvider);
    final answer = await client.memberPointsBannerController
        .memberPointsBanner();
    if (!answer.visible) return null;
    final image = answer.imageUrl?.trim() ?? '';
    return PointsBanner(
      title: _clean(answer.title),
      text: _clean(answer.text),
      imageUrl: image.isEmpty ? null : _absolute(image),
    );
  }

  static String? _clean(String? value) {
    final v = value?.trim();
    return v == null || v.isEmpty ? null : v;
  }

  /// Local image storage answers a path on the API server.
  String _absolute(String url) {
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    final base = _baseUrl ?? ApiConfig.baseUrl;
    return url.startsWith('/') ? '$base$url' : '$base/$url';
  }
}
