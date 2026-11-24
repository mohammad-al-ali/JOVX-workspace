import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/update_config.dart';
import '../../core/network/api_providers.dart';
import 'data/api_app_update_repository.dart';
import 'data/secure_storage_postponed_update_store.dart';
import 'domain/app_update.dart';

// Composition root of the feature: the only place that knows the plugins and the data layer.
// Presentation depends on the domain types these providers expose.

/// Implemented in the Android `AppUpdateVerifier` (package name + signing certificate check).
const _native = MethodChannel('jovx/app_update');

final postponedUpdateStoreProvider = Provider<PostponedUpdateStore>((ref) => const SecureStoragePostponedUpdateStore());

final appUpdateRepositoryProvider = Provider<AppUpdateRepository>((ref) {
  return ApiAppUpdateRepository(
    api: ref.watch(jovxApiProvider),
    app: 'admin',
    allowedUrlPrefix: UpdateConfig.allowedUrlPrefix,
    installedBuild: () async => int.parse((await PackageInfo.fromPlatform()).buildNumber),
    cacheDirectory: getTemporaryDirectory,
    verifyApk: (path) async => await _native.invokeMethod<bool>('verifyApk', {'path': path}) ?? false,
    openInstaller: (path) async {
      final result = await OpenFilex.open(path, type: 'application/vnd.android.package-archive');
      return result.type == ResultType.done;
    },
  );
});

final updateLinkOpenerProvider = Provider<UpdateLinkOpener>(
  (ref) => (url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
);
