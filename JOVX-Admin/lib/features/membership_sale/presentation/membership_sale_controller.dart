import 'dart:math';

import 'package:flutter/foundation.dart';

import '../domain/membership_sale.dart';

/// One opened sale form: the plans to pick from and the submit.
///
/// [requestId] is made once per form and sent with every attempt, so a retry
/// after a lost answer returns the first sale instead of selling twice. The
/// controller never keeps what the seller typed (the recovery code included).
class MembershipSaleController extends ChangeNotifier {
  MembershipSaleController(this.repository, {String? requestId})
    : requestId = requestId ?? _uuid();

  final MembershipSaleRepository repository;
  final String requestId;

  List<SalePlan> plans = const [];
  bool loadingPlans = false;

  /// Why the plans could not be loaded; null when they were.
  MembershipSaleFailure? plansFailure;
  bool busy = false;

  /// Why the last attempt was refused; null before one and after a success.
  MembershipSaleFailure? failure;

  /// The recorded sale; once set the form is finished.
  SoldMembership? sold;
  bool _disposed = false;

  Future<void> loadPlans() async {
    if (loadingPlans) return;
    loadingPlans = true;
    plansFailure = null;
    _notify();
    try {
      plans = await repository.activePlans();
    } on MembershipSaleException catch (error) {
      plansFailure = error.reason;
    } catch (_) {
      plansFailure = MembershipSaleFailure.unknown;
    } finally {
      loadingPlans = false;
      _notify();
    }
  }

  /// Sends the sale. Returns true when the server recorded it (see [sold]).
  Future<bool> submit(MembershipSale sale) async {
    if (busy || sold != null) return false;
    busy = true;
    failure = null;
    _notify();
    try {
      sold = await repository.sell(requestId, sale);
      return true;
    } on MembershipSaleException catch (error) {
      failure = error.reason;
      return false;
    } catch (_) {
      failure = MembershipSaleFailure.unknown;
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  static final _random = Random.secure();

  static String _uuid() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
