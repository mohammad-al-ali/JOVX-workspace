import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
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
    this.verifyTimeout = const Duration(seconds: 60),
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

  /// How long the signature check may take before the file is treated as not genuine.
  final Duration verifyTimeout;
  final JovxApi _api;
  final Future<int> Function() _installedBuild;
  final Future<Directory> Function() _cacheDirectory;
  final ApkVerifier _verifyApk;
  final Future<bool> Function(String path) _openInstaller;
  final Dio _downloader;
  bool _downloading = false;

  /// The running download's token, so [cancelDownload] can stop it.
  CancelToken? _cancel;

  /// The member asked to stop the running download.
  bool _cancelRequested = false;
  bool _installing = false;

  /// A file was given to the system installer in this run of the app; it may still be reading it.
  bool _handedOff = false;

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
    final problem = action == UpdateAction.none
        ? null
        : _linkProblem(url) ??
            (!_digest.hasMatch(sha) ? 'the digest is not a SHA-256' : null) ??
            (size <= 0 ? 'the size is missing' : null) ??
            (build <= installed ? 'build $build is not newer than the installed build $installed' : null);
    if (action == UpdateAction.none || problem != null) {
      // Says why in debug and profile builds; a release build stays silent.
      if (problem != null && !kReleaseMode) debugPrint('[JOVX UPDATE] offer ignored: $problem');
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
      requiredAfter: response.requiredAfter?.toLocal(),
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
    _cancelRequested = false;
    final cancel = _cancel = CancelToken();
    try {
      try {
        await directory.create(recursive: true);
        if (await _matches(file, update)) return file.path;
        await _removeOldDownloads(directory);
        if (_cancelRequested) throw const AppUpdateFailure(AppUpdateFailureKind.cancelled);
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
      } on Object catch (error) {
        await _delete(part);
        final kind = oversize
            ? AppUpdateFailureKind.tooLarge
            : _cancelRequested
                ? AppUpdateFailureKind.cancelled
                : downloadFailureKind(error);
        _log(kind, error);
        throw AppUpdateFailure(kind);
      }
      if (_cancelRequested) {
        await _delete(part);
        throw const AppUpdateFailure(AppUpdateFailureKind.cancelled);
      }
      if (oversize || !await _matches(part, update)) {
        await _delete(part);
        throw AppUpdateFailure(oversize ? AppUpdateFailureKind.tooLarge : AppUpdateFailureKind.integrity);
      }
      try {
        await part.rename(file.path);
      } on Object catch (error) {
        await _delete(part);
        final kind = downloadFailureKind(error);
        _log(kind, error);
        throw AppUpdateFailure(kind);
      }
      return file.path;
    } finally {
      _downloading = false;
      if (identical(_cancel, cancel)) _cancel = null;
    }
  }

  @override
  void cancelDownload() {
    if (!_downloading) return;
    _cancelRequested = true;
    final cancel = _cancel;
    if (cancel != null && !cancel.isCancelled) cancel.cancel();
  }

  /// Why a download or its file move failed, as far as the error tells.
  @visibleForTesting
  static AppUpdateFailureKind downloadFailureKind(Object error) {
    if (error is AppUpdateFailure) return error.kind;
    if (error is FileSystemException) {
      return _isDiskFull(error) ? AppUpdateFailureKind.storage : AppUpdateFailureKind.network;
    }
    if (error is SocketException) return AppUpdateFailureKind.offline;
    if (error is DioException) {
      return switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.sendTimeout =>
          AppUpdateFailureKind.timeout,
        DioExceptionType.connectionError => AppUpdateFailureKind.offline,
        DioExceptionType.unknown when error.error != null => downloadFailureKind(error.error!),
        _ => AppUpdateFailureKind.network,
      };
    }
    return AppUpdateFailureKind.network;
  }

  /// ENOSPC on Android and Linux (28), ERROR_DISK_FULL and ERROR_HANDLE_DISK_FULL on Windows (112, 39).
  static bool _isDiskFull(FileSystemException error) {
    final code = error.osError?.errorCode;
    return code == 28 || code == 112 || code == 39;
  }

  /// Says why in debug and profile builds, so a failure on a real phone can be diagnosed;
  /// a release build stays silent. Never prints the link itself.
  void _log(AppUpdateFailureKind kind, Object error) {
    if (kReleaseMode || kind == AppUpdateFailureKind.cancelled) return;
    final detail = switch (error) {
      DioException(:final type, :final response, :final error) =>
        'dio ${type.name}, status ${response?.statusCode ?? '-'}, cause ${error?.runtimeType ?? '-'}',
      FileSystemException(:final osError) => 'file system error ${osError?.errorCode ?? '-'}',
      _ => error.runtimeType.toString(),
    };
    debugPrint('[JOVX UPDATE] download failed (${kind.name}): $detail');
  }

  @override
  Future<void> install(String path) async {
    _installing = true;
    try {
      // Fail closed: a file that is not provably this app, signed with this app's key, is never opened.
      if (!await _genuine(path)) {
        await _delete(File(path));
        throw const AppUpdateFailure(AppUpdateFailureKind.integrity);
      }
      final bool opened;
      try {
        _handedOff = true;
        opened = await _openInstaller(path);
      } on Object {
        throw const AppUpdateFailure(AppUpdateFailureKind.install);
      }
      if (!opened) throw const AppUpdateFailure(AppUpdateFailureKind.install);
    } finally {
      _installing = false;
    }
  }

  /// Null when the link may be used, otherwise why not. Never includes more of the link than its host.
  ///
  /// The link must be https on the pinned host (compared without case, same port, no user info),
  /// with a path under the pinned path (compared with case), no query or fragment, and no way
  /// to climb out. A pinned prefix that is not `https://host/some/path/` trusts nothing.
  String? _linkProblem(String url) {
    final pinned = Uri.tryParse(allowedUrlPrefix);
    if (pinned == null ||
        pinned.scheme != 'https' ||
        pinned.host.isEmpty ||
        pinned.userInfo.isNotEmpty ||
        pinned.hasQuery ||
        pinned.hasFragment ||
        pinned.path.length <= 1 ||
        !pinned.path.endsWith('/')) {
      return 'the download location of this build is not a usable https prefix';
    }
    if (url.isEmpty) return 'it has no link';
    final link = Uri.tryParse(url);
    if (link == null || link.scheme != 'https' || link.host.isEmpty) return 'the link is not https';
    final host = link.host.toLowerCase();
    if (host != pinned.host.toLowerCase() || link.port != pinned.port || link.userInfo.isNotEmpty) {
      return 'the link host $host is not the download host';
    }
    if (link.hasQuery || link.hasFragment || url.contains('..') || url.toLowerCase().contains('%2e')) {
      return 'the link on $host is not a plain file path';
    }
    if (!link.path.startsWith(pinned.path)) return 'the link on $host is outside the download location';
    return null;
  }

  Future<bool> _genuine(String path) async {
    try {
      // A check that never answers is a failed check.
      return await _verifyApk(path).timeout(verifyTimeout);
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

  /// Nothing to install: drop whatever was downloaded before. Best effort, and only while no file
  /// can be in use: not during a download or an install, and not once a file went to the
  /// system installer in this run (it may still be reading it).
  Future<void> _clearCache() async {
    if (_downloading || _installing || _handedOff) return;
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
