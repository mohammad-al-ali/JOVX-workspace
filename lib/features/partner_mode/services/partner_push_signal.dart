import 'package:flutter/foundation.dart';

class PartnerPushSignal {
  PartnerPushSignal._();

  static final ValueNotifier<int> revision = ValueNotifier<int>(0);
  static bool _pendingOrdersOpen = false;
  static String? _pendingOrderId;

  static void bump() {
    revision.value += 1;
  }

  static void requestOrdersOpen({String? orderId}) {
    _pendingOrderId = orderId;
    _pendingOrdersOpen = true;
    bump();
  }

  static String? takePendingOrderId() {
    final value = _pendingOrderId;
    _pendingOrderId = null;
    return value;
  }

  static bool takePendingOrdersOpen() {
    final value = _pendingOrdersOpen;
    _pendingOrdersOpen = false;
    return value;
  }
}
