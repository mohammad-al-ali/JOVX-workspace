import 'sponsored_ads_admin.dart';

/// What an ad picture must look like. Display facts only: the server still
/// decides what it accepts and re-encodes every upload.
///
/// Sources:
/// - File limits: `AdAdministrationController.uploadAdCampaignImage` and the
///   backend `ImageProcessor` (JPEG or PNG up to 2 MB, stored as JPEG of at
///   most 1200 px on the long side). The backend has no per-place size.
/// - Ratio: the member app draws every ad place with `SponsoredAdBanner`,
///   whose default `aspectRatio` is 16 / 7, and no place overrides it.
abstract final class AdImageSpec {
  /// Largest upload the server takes (2 MB).
  static const maxBytes = 2 * 1024 * 1024;

  /// The server's longest edge after re-encoding.
  static const maxEdge = 1200;

  static const _ratioWidth = 16;
  static const _ratioHeight = 7;

  /// Width over height of the banner in the member app, for [place].
  static double ratioOf(AdPlace place) => switch (place) {
    AdPlace.homeTop || AdPlace.partnersList || AdPlace.storeTop || AdPlace.pointsTop =>
      _ratioWidth / _ratioHeight,
  };

  /// The picture is cropped once, to a ratio every place shares.
  static double get ratio => _ratioWidth / _ratioHeight;

  /// "16:7".
  static String get ratioLabel => '$_ratioWidth:$_ratioHeight';

  /// Pixels of the cropped picture: the full allowed width at [ratio].
  static int get outputWidth => maxEdge;
  static int get outputHeight => (maxEdge * _ratioHeight / _ratioWidth).round();
}
