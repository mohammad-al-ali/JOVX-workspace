import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/app_update.dart';

/// [AppUpdateRepository] on the Spring API (`GET /api/v1/app-updates`).
///
/// The APK itself is fetched from the URL the server returned, with a plain client:
/// no session token ever goes to the download host.
final class ApiAppUpdateRepository implements AppUpdateRepository {
  ApiAppUpdateRepository({
    required JovxApi api,
    required this.app,
    required Future<int> Function() installedBuild,
    required Future<Directory> Function() cacheDirectory,
    required Future<bool> Function(String path) openInstaller,
    Dio? downloader,
  })  : _api = api,
        _installedBuild = installedBuild,
        _cacheDirectory = cacheDirectory,
        _openInstaller = openInstaller,
        _downloader = downloader ?? Dio();

  /// `member` or `admin`.
  final String app;
  final JovxApi _api;
  final Future<int> Function() _installedBuild;
  final Future<Directory> Function() _cacheDirectory;
  final Future<bool> Function(String path) _openInstaller;
  final Dio _downloader;

  static final _digest = RegExp(r'^[0-9a-f]{64}$');

  @override
  Future<AppUpdate> check() async {
    final UpdateCheckResponse response;
    try {
      response = await _api.releaseController.check(
        app: app,
        platform: 'android',
        build: await _installedBuild(),
      );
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
    // An offer that cannot be verified is not an offer.
    if (action == UpdateAction.none || !url.startsWith('https://') || !_digest.hasMatch(sha) || size <= 0) {
      return AppUpdate.none;
    }
    return AppUpdate(
      action: action,
      versionName: response.latestVersionName ?? '',
      buildNumber: response.latestBuildNumber ?? 0,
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
    try {
      await directory.create(recursive: true);
      if (await _matches(file, update)) return file.path;
      await _removeOldDownloads(directory);
      await _downloader.download(
        update.downloadUrl,
        file.path,
        onReceiveProgress: (received, total) {
          final expected = total > 0 ? total : update.sizeBytes;
          onProgress?.call((received / expected).clamp(0.0, 1.0));
        },
      );
    } on Object {
      await _delete(file);
      throw const AppUpdateFailure(AppUpdateFailureKind.network);
    }
    if (!await _matches(file, update)) {
      await _delete(file);
      throw const AppUpdateFailure(AppUpdateFailureKind.integrity);
    }
    return file.path;
  }

  @override
  Future<void> install(String path) async {
    final bool opened;
    try {
      opened = await _openInstaller(path);
    } on Object {
      throw const AppUpdateFailure(AppUpdateFailureKind.install);
    }
    if (!opened) throw const AppUpdateFailure(AppUpdateFailureKind.install);
  }

  /// True only when the file has exactly the size and SHA-256 the server announced.
  Future<bool> _matches(File file, AppUpdate update) async {
    try {
      if (!await file.exists() || await file.length() != update.sizeBytes) return false;
      final digest = await sha256.bind(file.openRead()).first;
      return digest.toString() == update.sha256;
    } on Object {
      return false;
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
      // A leftover partial file is replaced on the next attempt.
    }
  }
}
