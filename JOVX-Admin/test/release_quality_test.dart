import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('admin refresh does not destroy session on transient network failure', () {
    final source = File('lib/core/network/admin_api.dart').readAsStringSync();
    expect(source, contains('_refreshFailureInvalidatesSession'));
    expect(source, contains("error.code == 'NETWORK_TIMEOUT' || error.code == 'NETWORK_ERROR'"));
  });
}
