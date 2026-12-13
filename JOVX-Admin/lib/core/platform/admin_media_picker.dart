import 'package:flutter/services.dart';

class AdminPickedVideo {
  final String path;
  final int durationSeconds;

  const AdminPickedVideo({required this.path, required this.durationSeconds});
}

class AdminMediaPicker {
  static const MethodChannel _channel = MethodChannel('jovx/admin_media_picker');

  static Future<String?> pickImage() async {
    return _channel.invokeMethod<String>('pickImage');
  }

  static Future<String?> pickPartnerImage() async {
    return _channel.invokeMethod<String>('pickPartnerImage');
  }

  static Future<String?> pickProductImage() async {
    return _channel.invokeMethod<String>('pickProductImage');
  }

  static Future<AdminPickedVideo?> pickVideo() async {
    final raw = await _channel.invokeMethod<Object?>('pickVideo');
    if (raw is! Map) return null;
    final path = (raw['path'] ?? '').toString();
    final duration = int.tryParse((raw['duration_seconds'] ?? '').toString()) ?? 0;
    if (path.isEmpty || duration < 5 || duration > 120) return null;
    return AdminPickedVideo(path: path, durationSeconds: duration);
  }

  static Future<String?> cropProductImage({
    required String sourcePath,
    required double left,
    required double top,
    required double width,
    required double height,
  }) async {
    return _channel.invokeMethod<String>('cropProductImage', {
      'sourcePath': sourcePath,
      'left': left,
      'top': top,
      'width': width,
      'height': height,
    });
  }

  static Future<String?> cropPartnerImage({
    required String sourcePath,
    required double left,
    required double top,
    required double width,
    required double height,
  }) async {
    return _channel.invokeMethod<String>('cropPartnerImage', {
      'sourcePath': sourcePath,
      'left': left,
      'top': top,
      'width': width,
      'height': height,
    });
  }

  /// Crops [sourcePath] to the given rectangle and scales it to
  /// [outputWidth] x [outputHeight] as a JPEG of at most 2 MB (ad pictures).
  static Future<String?> cropAdImage({
    required String sourcePath,
    required double left,
    required double top,
    required double width,
    required double height,
    required int outputWidth,
    required int outputHeight,
  }) async {
    return _channel.invokeMethod<String>('cropAdImage', {
      'sourcePath': sourcePath,
      'left': left,
      'top': top,
      'width': width,
      'height': height,
      'outputWidth': outputWidth,
      'outputHeight': outputHeight,
    });
  }
}
