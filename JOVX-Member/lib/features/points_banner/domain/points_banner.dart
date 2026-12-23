/// The banner administration put on the points pages: an optional picture,
/// title and text, with no link.
final class PointsBanner {
  const PointsBanner({this.title, this.text, this.imageUrl});

  final String? title;
  final String? text;

  /// A ready-to-load address (absolute), or null when there is no picture.
  final String? imageUrl;
}

/// Where the points banner comes from.
abstract interface class PointsBannerRepository {
  /// The banner to show, or null when the server says there is none. Throws
  /// when it cannot be read.
  Future<PointsBanner?> load();
}
