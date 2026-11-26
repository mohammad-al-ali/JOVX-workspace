import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/diagnostics/jovx_build_info.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';

void main() {
  test('diagnostics build identity is current', () {
    expect(JovxBuildInfo.version, '0.17.67');
    expect(JovxBuildInfo.buildNumber, 1767);
    expect(JovxBuildInfo.label, '0.17.67+1767');
  });

  test('network telemetry clears without secrets', () {
    JovxNetworkTelemetry.clear();
    expect(JovxNetworkTelemetry.recent, isEmpty);
  });

}
