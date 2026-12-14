import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../../../core/localization/jovx_partners_page_strings.dart';
import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../domain/partner_favourites_repository.dart';

/// What [PartnerFavouritesController.toggle] did.
class PartnerFavouriteOutcome {
  /// The heart's new state once the server accepted it; null when nothing was
  /// sent or the server refused.
  final bool? favourite;

  /// Why the server refused, in Arabic, for the member; null otherwise. The
  /// heart is back to what it was by then.
  final String? error;

  const PartnerFavouriteOutcome.changed(bool this.favourite) : error = null;

  /// Nothing was sent: signed out, or an earlier tap on the same partner is
  /// still on its way, or the account changed meanwhile.
  const PartnerFavouriteOutcome.ignored() : favourite = null, error = null;

  const PartnerFavouriteOutcome.refused(String this.error) : favourite = null;
}

/// The signed-in account's favourite partners, shared by every screen that
/// draws a heart (the partners page, Home's featured strip, a partner's page).
///
/// The ids are the partners' Spring ids. The server keeps the list; this holds
/// what it said, turns a heart at once when the member taps it, and turns it
/// back when the server refuses.
///
/// The list belongs to one account. [account] answers who is signed in now
/// (null when nobody is): whenever it names another account the ids of the
/// first are dropped before anything reads them, so a family member never sees
/// the holder's hearts.
class PartnerFavouritesController extends ChangeNotifier {
  final PartnerFavouritesRepository repository;

  /// Who is signed in now: any stable text for the account, null when signed
  /// out.
  final String? Function() account;

  PartnerFavouritesController({
    required this.repository,
    required this.account,
  });

  var _ids = <String>{};

  /// The account [_ids] were read for.
  String? _owner;
  bool _loaded = false;
  bool _failed = false;
  bool _disposed = false;

  /// Bumped whenever the list is dropped: answers for the earlier list are
  /// ignored.
  int _turn = 0;
  Future<void>? _running;

  /// Partners whose heart was tapped and the server has not answered yet.
  final _saving = <String>{};

  /// What the member changed while a read was on its way: the read may have
  /// been answered before those changes, so they win over it.
  Map<String, bool>? _edits;

  bool get _current {
    final who = account();
    return who != null && who == _owner;
  }

  /// A member is signed in.
  bool get signedIn => account() != null;

  /// The list of the signed-in account arrived at least once.
  bool get loaded => _current && _loaded;

  /// The last read failed (the hearts shown may be incomplete).
  bool get loadFailed => _current && _failed;

  /// The Spring ids of the partners the signed-in account marked.
  Set<String> get ids => _current ? UnmodifiableSetView(_ids) : const {};

  bool isFavourite(String partnerId) => _current && _ids.contains(partnerId);

  /// Reads the list from the server, once per account: later calls do nothing
  /// until [force]. Signed out, it drops the list instead.
  Future<void> load({bool force = false}) {
    final who = account();
    if (who == null) {
      clear();
      return Future.value();
    }
    if (_owner != who) _adopt(who);
    if (_loaded && !force) return Future.value();
    final running = _running;
    if (running != null) return running;
    final read = _read(who);
    _running = read;
    unawaited(
      read.whenComplete(() {
        // A list dropped meanwhile started a read of its own.
        if (identical(_running, read)) _running = null;
      }),
    );
    return read;
  }

  Future<void> _read(String who) async {
    final turn = _turn;
    // A heart still on its way is what the member chose, whatever the read
    // says about it.
    _edits = {for (final id in _saving) id: _ids.contains(id)};
    try {
      final read = await repository.ids();
      if (turn != _turn || account() != who) return;
      final next = {...read};
      for (final edit in _edits!.entries) {
        edit.value ? next.add(edit.key) : next.remove(edit.key);
      }
      _ids = next;
      _loaded = true;
      _failed = false;
    } catch (_) {
      // Keep the hearts as they are; a pull to refresh asks again.
      if (turn != _turn) return;
      _failed = true;
    } finally {
      if (turn == _turn) _edits = null;
      _notify();
    }
  }

  /// Turns the partner's heart and tells the server.
  ///
  /// The heart turns at once; when the server refuses it turns back and the
  /// outcome says why. Nothing is sent while the same partner's earlier tap is
  /// still on its way, or when nobody is signed in.
  Future<PartnerFavouriteOutcome> toggle(String partnerId) async {
    final who = account();
    if (who == null) return const PartnerFavouriteOutcome.ignored();
    if (_owner != who) _adopt(who);
    if (!_saving.add(partnerId)) return const PartnerFavouriteOutcome.ignored();
    final turn = _turn;
    final favourite = !_ids.contains(partnerId);
    _mark(partnerId, favourite);
    _notify();
    try {
      await repository.set(partnerId, favourite: favourite);
      if (turn != _turn) return const PartnerFavouriteOutcome.ignored();
      return PartnerFavouriteOutcome.changed(favourite);
    } catch (error) {
      if (turn != _turn) return const PartnerFavouriteOutcome.ignored();
      _mark(partnerId, !favourite);
      // The server did not change anything: a read that began before the tap
      // is right about this partner.
      _edits?.remove(partnerId);
      return PartnerFavouriteOutcome.refused(_messageFor(error));
    } finally {
      if (turn == _turn) {
        _saving.remove(partnerId);
        _notify();
      }
    }
  }

  /// Forgets everything: nobody is signed in, or another account is about to
  /// be.
  void clear() {
    if (_owner == null && _ids.isEmpty && !_loaded && _saving.isEmpty) return;
    _drop();
    _notify();
  }

  void _adopt(String who) {
    _drop();
    _owner = who;
    _notify();
  }

  void _drop() {
    _turn++;
    _ids = <String>{};
    _owner = null;
    _loaded = false;
    _failed = false;
    _saving.clear();
    _edits = null;
    _running = null;
  }

  void _mark(String partnerId, bool favourite) {
    favourite ? _ids.add(partnerId) : _ids.remove(partnerId);
    _edits?[partnerId] = favourite;
  }

  static String _messageFor(Object error) =>
      error is JovxApiException && error.code == 'PARTNER_NOT_FOUND'
      ? JovxPartnersPageStrings.favoritePartnerGone
      : JovxPartnersPageStrings.favoriteFailed;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
