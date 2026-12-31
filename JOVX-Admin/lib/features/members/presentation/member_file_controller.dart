import 'package:flutter/foundation.dart';

import '../../partner_registration/presentation/temporary_pin.dart';
import '../domain/member_directory.dart';

/// One opened member file: the member, the family (read when its section is
/// first opened) and what staff change in it. Every rule is the server's.
class MemberFileController extends ChangeNotifier {
  MemberFileController(this.repository, this.memberId);

  final MemberDirectoryRepository repository;
  final String memberId;

  MemberFile? file;
  bool loading = false, busy = false;

  /// Why the last load failed; null when it did not.
  MemberDirectoryFailure? failure;

  MemberFamily? family;
  bool familyLoading = false;
  MemberDirectoryFailure? familyFailure;

  /// Why the last suspension was refused; null before one and after a success.
  MemberDirectoryFailure? suspensionFailure;

  /// Why the last edit, card reactivation or deletion was refused; null before
  /// one and after a success.
  MemberDirectoryFailure? changeFailure;

  /// Why the last PIN reset was refused; null before one and after a success.
  MemberDirectoryFailure? pinFailure;

  bool _familyOpened = false;
  bool _disposed = false;

  /// Only hides the button: the server decides whether a card can be suspended.
  bool get canSuspendCard => file?.card?.status == MemberCardStatus.assigned;
  bool get canReactivateCard =>
      file?.card?.status == MemberCardStatus.suspended;

  Future<void> load() async {
    if (loading) return;
    loading = true;
    _notify();
    try {
      file = await repository.file(memberId);
      failure = null;
    } on MemberDirectoryException catch (error) {
      failure = error.reason;
    } catch (_) {
      failure = MemberDirectoryFailure.unknown;
    } finally {
      loading = false;
      _notify();
    }
    if (_familyOpened) await loadFamily();
  }

  /// The family section was opened: reads the family once.
  Future<void> openFamily() async {
    _familyOpened = true;
    if (family == null) await loadFamily();
  }

  Future<void> loadFamily() async {
    if (familyLoading) return;
    familyLoading = true;
    _notify();
    try {
      family = await repository.family(memberId);
      familyFailure = null;
    } on MemberDirectoryException catch (error) {
      familyFailure = error.reason;
    } catch (_) {
      familyFailure = MemberDirectoryFailure.unknown;
    } finally {
      familyLoading = false;
      _notify();
    }
  }

  /// Suspends the member's card; true when the server did it.
  Future<bool> suspendCard() async {
    if (busy || loading) return false;
    busy = true;
    suspensionFailure = null;
    _notify();
    var done = false;
    try {
      await repository.suspendCard(memberId);
      done = true;
    } on MemberDirectoryException catch (error) {
      suspensionFailure = error.reason;
    } catch (_) {
      suspensionFailure = MemberDirectoryFailure.unknown;
    } finally {
      busy = false;
      _notify();
    }
    if (done) await load();
    return done;
  }

  /// Brings the suspended card back; true when the server did it.
  Future<bool> reactivateCard() =>
      _change(() => repository.reactivateCard(memberId));

  /// Links another printed card in place of the current one.
  Future<bool> replaceCard({
    required String cardCode,
    String recoveryCode = '',
  }) => _change(
    () => repository.replaceCard(
      memberId,
      cardCode: cardCode,
      recoveryCode: recoveryCode,
    ),
  );

  Future<bool> updateIdentity({required String name, required String phone}) =>
      _change(
        () => repository.updateIdentity(memberId, name: name, phone: phone),
      );

  /// Deletes the member; there is no file to read afterwards.
  Future<bool> delete() =>
      _change(() => repository.delete(memberId), reload: false);

  Future<bool> _change(
    Future<void> Function() request, {
    bool reload = true,
  }) async {
    if (busy || loading) return false;
    busy = true;
    changeFailure = null;
    _notify();
    var done = false;
    try {
      await request();
      done = true;
    } on MemberDirectoryException catch (error) {
      changeFailure = error.reason;
    } catch (_) {
      changeFailure = MemberDirectoryFailure.unknown;
    } finally {
      busy = false;
      _notify();
    }
    if (done && reload) await load();
    return done;
  }

  /// Sets a new PIN and returns it, to be shown once; null when the server refused.
  Future<String?> resetPin() async {
    if (busy || loading) return null;
    busy = true;
    pinFailure = null;
    _notify();
    final pin = newTemporaryPin();
    try {
      await repository.resetPin(memberId, pin);
      return pin;
    } on MemberDirectoryException catch (error) {
      pinFailure = error.reason;
    } catch (_) {
      pinFailure = MemberDirectoryFailure.unknown;
    } finally {
      busy = false;
      _notify();
    }
    return null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
