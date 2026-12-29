import 'package:jovx_image_upload/jovx_image_upload.dart';
import 'package:jovx_scanner/jovx_scanner.dart';

import 'jovx_l10n.dart';

/// Gives the shared packages this app's translation. Each text is read when it
/// is shown, so this is called once and follows the chosen language.
void useMemberTextsInSharedPackages() {
  JovxScanStrings.texts = const _ScanTexts();
  ImageUploadStrings.texts = const _ImageUploadTexts();
}

class _ScanTexts extends JovxScanTexts {
  const _ScanTexts();

  @override
  String get readsByItself => jovxL10n.scanReadsByItself;
  @override
  String get cameraUnavailable => jovxL10n.scanCameraUnavailable;
  @override
  String get permissionHint => jovxL10n.scanPermissionHint;
  @override
  String get toggleFlash => jovxL10n.scanToggleFlash;
  @override
  String get switchCamera => jovxL10n.scanSwitchCamera;
}

class _ImageUploadTexts extends ImageUploadTexts {
  const _ImageUploadTexts();

  @override
  String get previewTitle => jovxL10n.imagePreviewTitle;
  @override
  String get asShown => jovxL10n.imageAsShown;
  @override
  String get wholePicture => jovxL10n.imageWholePicture;
  @override
  String get upload => jovxL10n.imageUpload;
  @override
  String get use => jovxL10n.imageUse;
  @override
  String get pickAnother => jovxL10n.imagePickAnother;
  @override
  String get recrop => jovxL10n.imageRecrop;
  @override
  String get cancel => jovxL10n.commonCancel;
  @override
  String get close => jovxL10n.commonClose;
  @override
  String get unreadable => jovxL10n.imageUnreadable;
  @override
  String tooLarge(String size) => jovxL10n.imageTooLarge(size);
  @override
  String sizeOf(String size) => jovxL10n.imageSizeOf(size);
  @override
  String kilobytes(String value) => jovxL10n.imageKilobytes(value);
  @override
  String megabytes(String value) => jovxL10n.imageMegabytes(value);
  @override
  String get cropTitle => jovxL10n.imageCropTitle;
  @override
  String get cropHint => jovxL10n.imageCropHint;
  @override
  String get cropReset => jovxL10n.imageCropReset;
  @override
  String get cropDone => jovxL10n.imageCropDone;
  @override
  String get cropWorking => jovxL10n.imageCropWorking;
  @override
  String get zoomOut => jovxL10n.imageZoomOut;
  @override
  String get zoomIn => jovxL10n.imageZoomIn;
  @override
  String get cropInvalid => jovxL10n.imageCropInvalid;
  @override
  String get cropMissing => jovxL10n.imageCropMissing;
  @override
  String get cropTooBig => jovxL10n.imageCropTooBig;
  @override
  String get cropFailed => jovxL10n.imageCropFailed;
}
