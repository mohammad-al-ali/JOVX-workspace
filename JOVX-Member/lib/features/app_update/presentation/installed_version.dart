import 'package:package_info_plus/package_info_plus.dart';

/// The installed version as people read it, for example `1.2.3`.
Future<String> installedVersion() async => shortVersion((await PackageInfo.fromPlatform()).version);

/// Drops the build number from a release's name: `1.2.3+2004` reads `1.2.3`.
/// The update check compares build numbers; people never need them.
String shortVersion(String name) => name.split('+').first.trim();
