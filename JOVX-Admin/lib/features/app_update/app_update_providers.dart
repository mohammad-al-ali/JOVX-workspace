import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/update_config.dart';
import '../../core/network/api_providers.dart';
import 'data/api_app_update_repository.dart';
import 'data/native_app_update.dart';
import 'data/secure_storage_postponed_update_store.dart';
import 'domain/app_update.dart';

// Composition root of the feature: the only place that knows the plugins and the data layer.
// Presentation depends on the domain types these providers expose.

/// The signing certificate check and the hand-off to the system installer, on the Android side.
const _native = NativeAppUpdate();

final postponedUpdateStoreProvider = Provider<PostponedUpdateStore>((ref) => const SecureStoragePostponedUpdateStore());

final appUpdateRepositoryProvider = Provider<AppUpdateRepository>((ref) {
  return ApiAppUpdateRepository(
    api: ref.watch(jovxApiProvider),
    app: 'admin',
    allowedUrlPrefix: UpdateConfig.allowedUrlPrefix,
    installedBuild: () async => int.parse((await PackageInfo.fromPlatform()).buildNumber),
    cacheDirectory: getTemporaryDirectory,
    verifyApk: _native.verifyApk,
    openInstaller: _native.openInstaller,
  );
});

final updateLinkOpenerProvider = Provider<UpdateLinkOpener>(
  (ref) => (url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
);
