import 'package:jovx_image_upload/jovx_image_upload.dart';

/// The rules and the look of every picture Member uploads. Size and shape of
/// the file are the native picker's job; these say how it is previewed.
abstract final class MemberImageUploads {
  /// The account picture, shown in a circle.
  static const avatar = ImageUploadSpec(circular: true);

  static const storeLogo = ImageUploadSpec(displayRatio: 1);

  /// Members see it on a 4:3 product card.
  static const partnerProduct = ImageUploadSpec(displayRatio: 4 / 3);
}
