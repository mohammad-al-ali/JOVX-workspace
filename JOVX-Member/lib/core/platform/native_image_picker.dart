import 'package:flutter/services.dart';

class NativeImagePicker {
  static const MethodChannel _channel =
      MethodChannel('jovx/media_picker');

  const NativeImagePicker();

  Future<String?> pickImage() async {
    try {
      return await _channel.invokeMethod<String>('pickImage');
    } on PlatformException catch (error) {
      throw NativeImagePickerException(
        error.code,
        error.message ?? '',
      );
    }
  }

  /// Picks and prepares a product image as a bounded JPEG cache file.
  ///
  /// Returning a file path keeps multipart uploads streaming and avoids the
  /// memory overhead of a base64 data URI.
  Future<String?> pickProductImageFile({
    int maxBytes = 1450000,
    int maxDimension = 1600,
  }) async {
    try {
      return await _channel.invokeMethod<String>(
        'pickProductImageFile',
        <String, dynamic>{
          'maxBytes': maxBytes,
          'maxDimension': maxDimension,
        },
      );
    } on PlatformException catch (error) {
      throw NativeImagePickerException(
        error.code,
        error.message ?? '',
      );
    }
  }


  Future<String?> captureJpegDataUri({
    bool square = false,
    int maxBytes = 900000,
    int maxDimension = 1200,
    bool enhance = false,
  }) async {
    try {
      return await _channel.invokeMethod<String>(
        'captureJpegDataUri',
        <String, dynamic>{
          'square': square,
          'maxBytes': maxBytes,
          'maxDimension': maxDimension,
          'enhance': enhance,
        },
      );
    } on PlatformException catch (error) {
      throw NativeImagePickerException(
        error.code,
        error.message ?? '',
      );
    }
  }
  Future<String?> pickJpegDataUri({
    bool square = false,
    int maxBytes = 900000,
    int maxDimension = 1200,
    bool enhance = false,
  }) async {
    try {
      return await _channel.invokeMethod<String>(
        'pickJpegDataUri',
        <String, dynamic>{
          'square': square,
          'maxBytes': maxBytes,
          'maxDimension': maxDimension,
          'enhance': enhance,
        },
      );
    } on PlatformException catch (error) {
      throw NativeImagePickerException(
        error.code,
        error.message ?? '',
      );
    }
  }
}

class NativeImagePickerException implements Exception {
  final String code;
  final String message;

  const NativeImagePickerException(
    this.code,
    this.message,
  );

  @override
  String toString() =>
      'NativeImagePickerException($code, $message)';
}
