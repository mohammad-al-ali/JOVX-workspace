import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/app_update.dart';

/// Tells whether the APK at [path] is a build of this app signed with the key this app is signed with.
typedef ApkVerifier = Future<bool> Function(String path);

Future<String> _sha256OfFile(String path) async => (await sha256.bind(File(path).openRead()).first).toString();

/// Hashes on another isolate so a large APK never blocks the UI.
/// Top-level on purpose: the closure sent to the isolate captures only [path].
Future<String> _sha256InBackground(String path) => Isolate.run(() => _sha256OfFile(path));

/// [AppUpdateRepository] on the Spring API (`GET /api/v1/app-updates`).
///
/// The APK itself is fetched from the URL the server returned, with a plain client:
/// no session token ever goes to the download host.
final class ApiAppUpdateRepository implements AppUpdateRepository {
  ApiAppUpdateRepository({
    required JovxApi api,
    required this.app,
    required this.allowedUrlPrefix,
    required Future<int> Function() installedBuild,
    required Future<Directory> Function() cacheDirectory,
    required ApkVerifier verifyApk,
    required Future<bool> Function(String path) openInstaller,
    Dio? downloader,
  })  : _api = api,
        _installedBuild = installedBuild,
        _cacheDirectory = cacheDirectory,
        _verifyApk = verifyApk,
        _openInstaller = openInstaller,
        _downloader = downloader ??
            Dio(BaseOptions(connectTimeout: const Duration(seconds: 15), receiveTimeout: const Duration(seconds: 30)));

  /// `member` or `admin`.
  final String app;

  /// The only place an update may be downloaded from. An offer pointing elsewhere is ignored.
  final String allowedUrlPrefix;
  final JovxApi _api;
  final Future<int> Function() _installedBuild;
  final Future<Directory> Function() _cacheDirectory;
  final ApkVerifier _verifyApk;
  final Future<bool> Function(String path) _openInstaller;
  final Dio _downloader;
  bool _downloading = false;

  static final _digest = RegExp(r'^[0-9a-f]{64}$');

  @override
  Future<AppUpdate> check() async {
    final int installed;
    final UpdateCheckResponse response;
    try {
      // An installed build that cannot be read is a failed check, not a reason to offer anything.
      installed = await _installedBuild();
      response = await _api.releaseController.check(app: app, platform: 'android', build: installed);
    } on Object {
      throw const AppUpdateFailure(AppUpdateFailureKind.network);
    }
    final action = switch (response.action?.toJson()) {
      'REQUIRED' => UpdateAction.required,
      'OPTIONAL' => UpdateAction.optional,
      _ => UpdateAction.none,
    };
    final url = response.downloadUrl ?? '';
    final sha = response.sha256 ?? '';
    final size = response.sizeBytes ?? 0;
    final build = response.latestBuildNumber ?? 0;
    // An offer that cannot be verified, comes from elsewhere or is not newer is not an offer.
    if (action == UpdateAction.none ||
        !_trustedUrl(url) ||
        !_digest.hasMatch(sha) ||
        size <= 0 ||
        build <= installed) {
      await _clearCache();
      return AppUpdate.none;
    }
    return AppUpdate(
      action: action,
      versionName: response.latestVersionName ?? '',
      buildNumber: build,
      downloadUrl: url,
      sha256: sha,
      sizeBytes: size,
      notes: response.notes ?? '',
    );
  }

  @override
  Future<String> download(AppUpdate update, {void Function(double progress)? onProgress}) async {
    final directory = Directory('${(await _cacheDirectory()).path}/app_update');
    final file = File('${directory.path}/jovx-$app-${update.buildNumber}.apk');
    // Bytes land in the .part file; only a verified file ever gets the final name.
    final part = File('${file.path}.part');
    var oversize = false;
    _downloading = true;
    try {
      try {
        await directory.create(recursive: true);
        if (await _matches(file, update)) return file.path;
        await _removeOldDownloads(directory);
        final cancel = CancelToken();
        await _downloader.download(
          update.downloadUrl,
          part.path,
          cancelToken: cancel,
          onReceiveProgress: (received, total) {
            if (received > update.sizeBytes || total > update.sizeBytes) {
              // More than the server announced: stop now instead of filling the disk.
              oversize = true;
              if (!cancel.isCancelled) cancel.cancel();
              return;
            }
            onProgress?.call((received / update.sizeBytes).clamp(0.0, 1.0));
          },
        );
      } on Object {
        await _delete(part);
        throw AppUpdateFailure(oversize ? AppUpdateFailureKind.integrity : AppUpdateFailureKind.network);
      }
      if (oversize || !await _matches(part, update)) {
        await _delete(part);
        throw const AppUpdateFailure(AppUpdateFailureKind.integrity);
      }
      try {
        await part.rename(file.path);
      } on Object {
        await _delete(part);
        throw const AppUpdateFailure(AppUpdateFailureKind.network);
      }
      return file.path;
    } finally {
      _downloading = false;
    }
  }

  @override
  Future<void> install(String path) async {
    // Fail closed: a file that is not provably this app, signed with this app's key, is never opened.
    if (!await _genuine(path)) {
      await _delete(File(path));
      throw const AppUpdateFailure(AppUpdateFailureKind.integrity);
    }
    final bool opened;
    try {
      opened = await _openInstaller(path);
    } on Object {
      throw const AppUpdateFailure(AppUpdateFailureKind.install);
    }
    if (!opened) throw const AppUpdateFailure(AppUpdateFailureKind.install);
  }

  /// https, under the pinned prefix, and with no way to climb out of it.
  bool _trustedUrl(String url) {
    if (!allowedUrlPrefix.startsWith('https://') || !url.startsWith('https://')) return false;
    if (url.contains('..') || url.toLowerCase().contains('%2e')) return false;
    return url.startsWith(allowedUrlPrefix);
  }

  Future<bool> _genuine(String path) async {
    try {
      return await _verifyApk(path);
    } on Object {
      return false;
    }
  }

  /// True only when the file has exactly the size and SHA-256 the server announced.
  Future<bool> _matches(File file, AppUpdate update) async {
    try {
      if (!await file.exists() || await file.length() != update.sizeBytes) return false;
      return await _sha256InBackground(file.path) == update.sha256;
    } on Object {
      return false;
    }
  }

  /// Nothing to install: drop whatever was downloaded before. Best effort.
  Future<void> _clearCache() async {
    if (_downloading) return;
    try {
      final directory = Directory('${(await _cacheDirectory()).path}/app_update');
      if (await directory.exists()) await directory.delete(recursive: true);
    } on Object {
      // Left for the next check.
    }
  }

  Future<void> _removeOldDownloads(Directory directory) async {
    await for (final entry in directory.list()) {
      if (entry is File) await _delete(entry);
    }
  }

  Future<void> _delete(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on Object {
      // A leftover file is removed before the next download and never reused unverified.
    }
  }
}
