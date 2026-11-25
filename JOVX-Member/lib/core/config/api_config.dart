import 'package:flutter/foundation.dart';

/// Where the JOVX Spring API lives. Set per build with `--dart-define`:
///
/// ```text
/// flutter run --dart-define=JOVX_API_BASE_URL=http://10.0.2.2:18080
/// flutter build apk --release --dart-define=JOVX_API_BASE_URL=https://api.example.com
/// ```
///
/// Debug builds fall back to the Android emulator's alias for the host machine. Release builds have no fallback:
/// shipping without an explicit URL fails loudly instead of calling a wrong server. Release builds also refuse
/// anything but `https`, so PINs and session tokens never travel in clear text.
abstract final class ApiConfig {
  static const _fromEnvironment = String.fromEnvironment('JOVX_API_BASE_URL');
  static const _debugDefault = 'http://10.0.2.2:18080';

  static String get baseUrl => resolve(_fromEnvironment, isDebug: kDebugMode);

  /// Pure for testing: picks the base URL from the defined value and build mode.
  @visibleForTesting
  static String resolve(String defined, {required bool isDebug}) {
    final value = defined.trim();
    if (value.isNotEmpty) {
      final uri = Uri.tryParse(value);
      if (!isDebug && (uri == null || uri.scheme.toLowerCase() != 'https' || uri.host.isEmpty)) {
        throw StateError('JOVX_API_BASE_URL must be an https:// URL in a release build.');
      }
      return value.endsWith('/') ? value.substring(0, value.length - 1) : value;
    }
    if (isDebug) return _debugDefault;
    throw StateError('JOVX_API_BASE_URL is not set. Build with --dart-define=JOVX_API_BASE_URL=https://...');
  }
}
