import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/points_banner.dart';

/// [PointsBannerRepository] on `/admin/points-banner`.
final class ApiPointsBannerRepository implements PointsBannerRepository {
  ApiPointsBannerRepository(this.api, {required this.baseUrl});

  final JovxApi api;

  /// Prefixed to a picture path that the server answers without a host.
  final String baseUrl;

  PointsBannerAdministrationControllerClient get _admin =>
      api.pointsBannerAdministrationController;

  @override
  Future<PointsBanner> read() =>
      _call(() async => _banner(await _admin.adminPointsBanner()));

  @override
  Future<PointsBanner> save({
    required String title,
    required String text,
    required bool enabled,
    PointsBannerAudience? audience,
  }) => _call(
    () async => _banner(
      await _admin.savePointsBanner(
        body: SavePointsBannerRequest(
          title: title.trim(),
          text: text.trim(),
          enabled: enabled,
          audience: audience == null
              ? null
              : SavePointsBannerRequestAudience.fromJson(_wire[audience]),
        ),
      ),
    ),
  );

  @override
  Future<PointsBanner> uploadImage(String filePath) => _call(
    () async => _banner(
      await _admin.uploadPointsBannerImage(
        body: FormData.fromMap({
          'file': await MultipartFile.fromFile(
            filePath,
            filename: filePath.split(RegExp(r'[\\/]')).last,
            contentType: DioMediaType(
              'image',
              filePath.toLowerCase().endsWith('.png') ? 'png' : 'jpeg',
            ),
          ),
        }),
      ),
    ),
  );

  @override
  Future<PointsBanner> removeImage() =>
      _call(() async => _banner(await _admin.removePointsBannerImage()));

  static const _wire = {
    PointsBannerAudience.everyone: 'ALL',
    PointsBannerAudience.holder: 'HOLDER',
    PointsBannerAudience.family: 'FAMILY',
  };

  static PointsBannerAudience? _audience(String? name) {
    for (final entry in _wire.entries) {
      if (entry.value == name) return entry.key;
    }
    return null;
  }

  PointsBanner _banner(AdminPointsBanner view) => PointsBanner(
    title: view.title,
    text: view.text,
    imageUrl: _absolute(view.imageUrl),
    enabled: view.enabled,
    audience: _audience(view.audience?.toJson()),
    visible: view.visible,
    updatedAt: view.updatedAt,
    updatedBy: view.updatedBy,
  );

  String? _absolute(String? url) {
    final value = (url ?? '').trim();
    if (value.isEmpty) return null;
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    return value.startsWith('/') ? '$baseUrl$value' : '$baseUrl/$value';
  }

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw PointsBannerException(failureOf(ApiFailure.from(error)));
    }
  }

  static PointsBannerFailure failureOf(ApiFailure failure) =>
      switch (failure.code) {
        'INVALID_POINTS_BANNER_TITLE' => PointsBannerFailure.invalidTitle,
        'INVALID_POINTS_BANNER_TEXT' => PointsBannerFailure.invalidText,
        'INVALID_POINTS_BANNER' ||
        'INVALID_REQUEST' => PointsBannerFailure.invalidBanner,
        'IMAGE_TOO_LARGE' => PointsBannerFailure.imageTooLarge,
        'IMAGE_TYPE_NOT_ALLOWED' ||
        'IMAGE_UNREADABLE' => PointsBannerFailure.imageType,
        'IMAGE_UPLOAD_IN_PROGRESS' ||
        'IMAGE_PROCESSING_BUSY' => PointsBannerFailure.imageBusy,
        'IMAGE_STORAGE_FAILED' ||
        'IMAGE_STORAGE_NOT_CONFIGURED' => PointsBannerFailure.imageStorage,
        _ when failure.isNetwork => PointsBannerFailure.network,
        _ when failure.isForbidden => PointsBannerFailure.forbidden,
        _ when failure.status == 413 => PointsBannerFailure.imageTooLarge,
        _ => PointsBannerFailure.unknown,
      };
}
