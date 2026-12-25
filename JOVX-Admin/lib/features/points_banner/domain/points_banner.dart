// The points banner as administration manages it: one banner (image, title,
// text, no link) shown to card holders and family members on the points page
// and the points store. The server owns every rule; these types only carry
// what it answers.

/// Who sees the banner while it is on.
enum PointsBannerAudience {
  everyone,

  /// The card holder only («العضو الأساسي»).
  holder,
  family,
}

/// The banner as the server holds it.
class PointsBanner {
  final String title;
  final String text;

  /// Absolute address of the picture; null when there is none.
  final String? imageUrl;
  final bool enabled;

  /// Null when the server does not know audiences yet: everyone sees it then.
  final PointsBannerAudience? audience;

  /// Its audience sees it now (switched on and written).
  final bool visible;
  final DateTime updatedAt;
  final String? updatedBy;

  const PointsBanner({
    required this.title,
    required this.text,
    this.imageUrl,
    required this.enabled,
    this.audience,
    required this.visible,
    required this.updatedAt,
    this.updatedBy,
  });

  bool get hasImage => (imageUrl ?? '').isNotEmpty;
}

/// Why the server refused a request, in its terms.
enum PointsBannerFailure {
  invalidTitle,
  invalidText,

  /// Switched on with an empty title or text (or any other bad request).
  invalidBanner,
  imageTooLarge,
  imageType,
  imageBusy,
  imageStorage,
  forbidden,
  network,
  unknown,
}

final class PointsBannerException implements Exception {
  final PointsBannerFailure reason;
  const PointsBannerException(this.reason);
}

abstract interface class PointsBannerRepository {
  Future<PointsBanner> read();

  /// Replaces title, text, the switch and the audience (null leaves it as it
  /// is); the image has its own calls.
  Future<PointsBanner> save({
    required String title,
    required String text,
    required bool enabled,
    PointsBannerAudience? audience,
  });

  /// Uploads or replaces the picture at [filePath] (JPEG or PNG, up to 2 MB).
  Future<PointsBanner> uploadImage(String filePath);

  Future<PointsBanner> removeImage();
}
