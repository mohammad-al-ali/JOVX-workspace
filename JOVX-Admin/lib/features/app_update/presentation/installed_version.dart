import 'package:package_info_plus/package_info_plus.dart';

/// The installed version as the server names releases, for example `1.2.3+2004`.
/// The build number tells two builds of one version apart.
Future<String> installedVersion() async {
  final info = await PackageInfo.fromPlatform();
  return info.buildNumber.isEmpty ? info.version : '${info.version}+${info.buildNumber}';
}
