import 'package:flutter/foundation.dart';

class PartnerPushSignal {
  PartnerPushSignal._();

  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static void bump() {
    revision.value += 1;
  }
}
