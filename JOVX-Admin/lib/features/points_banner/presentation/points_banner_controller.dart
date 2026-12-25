import 'package:flutter/foundation.dart';

import '../domain/points_banner.dart';

/// State and actions of the banner screen. The server holds the truth; the
/// controller holds the draft the staff member is typing and what the last
/// answer said. Actions return the refusal, or null.
class PointsBannerController extends ChangeNotifier {
  PointsBannerController(this.repository);

  final PointsBannerRepository repository;

  /// Limits shown by the counters. The server enforces the same ones.
  static const titleLimit = 60;
  static const textLimit = 140;

  PointsBanner? banner;
  bool loading = false;

  /// The first read failed; why.
  PointsBannerFailure? loadFailure;

  bool enabled = false;

  /// Null while the server does not know audiences.
  PointsBannerAudience? audience;
  String title = '';
  String text = '';
  bool saving = false;
  bool imageBusy = false;
  bool _disposed = false;

  bool get failed => loadFailure != null;
  bool get busy => saving || imageBusy;

  /// What members would see if the draft were saved now.
  bool get draftVisible =>
      enabled && title.trim().isNotEmpty && text.trim().isNotEmpty;

  bool get dirty {
    final saved = banner;
    if (saved == null) return false;
    return enabled != saved.enabled ||
        audience != saved.audience ||
        title.trim() != saved.title ||
        text.trim() != saved.text;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    if (loading) return;
    loading = true;
    loadFailure = null;
    _notify();
    try {
      final read = await repository.read();
      banner = read;
      _adopt(read);
    } catch (error) {
      loadFailure = _reason(error);
    } finally {
      loading = false;
      _notify();
    }
  }

  void _adopt(PointsBanner read) {
    enabled = read.enabled;
    audience = read.audience;
    title = read.title;
    text = read.text;
  }

  void setEnabled(bool value) {
    enabled = value;
    _notify();
  }

  void setAudience(PointsBannerAudience value) {
    audience = value;
    _notify();
  }

  void setTitle(String value) {
    title = value;
    _notify();
  }

  void setText(String value) {
    text = value;
    _notify();
  }

  /// Saves title, text, the switch and the audience. An enabled banner with an empty title
  /// or text is refused without a request (the server refuses it too).
  Future<PointsBannerFailure?> save() async {
    if (busy) return null;
    if (enabled && (title.trim().isEmpty || text.trim().isEmpty)) {
      return PointsBannerFailure.invalidBanner;
    }
    saving = true;
    _notify();
    try {
      final saved = await repository.save(
        title: title,
        text: text,
        enabled: enabled,
        audience: audience,
      );
      banner = saved;
      _adopt(saved);
      return null;
    } catch (error) {
      return _reason(error);
    } finally {
      saving = false;
      _notify();
    }
  }

  Future<PointsBannerFailure?> uploadImage(String path) =>
      _imageAction(() => repository.uploadImage(path));

  Future<PointsBannerFailure?> removeImage() =>
      _imageAction(repository.removeImage);

  /// The picture has its own calls; the draft the staff member is typing is
  /// kept, only the picture and the status come from the answer.
  Future<PointsBannerFailure?> _imageAction(
    Future<PointsBanner> Function() call,
  ) async {
    if (busy) return null;
    imageBusy = true;
    _notify();
    try {
      banner = await call();
      return null;
    } catch (error) {
      return _reason(error);
    } finally {
      imageBusy = false;
      _notify();
    }
  }

  static PointsBannerFailure _reason(Object error) => error
          is PointsBannerException
      ? error.reason
      : PointsBannerFailure.unknown;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
