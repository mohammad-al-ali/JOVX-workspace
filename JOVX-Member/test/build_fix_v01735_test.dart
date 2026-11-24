import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Home V3 keeps required catalog and store controller imports', () {
    final home = File('lib/features/home/presentation/home_screen.dart').readAsStringSync();
    expect(home, contains("../../catalog/data/catalog_repository.dart"));
    expect(home, contains("../../points/presentation/points_screen.dart"));
    expect(home, contains('PartnerSummary'));
    expect(home, contains('PointsScreen(controller: controller)'));
  });

  test('V3 chrome only uses baseline shadow members', () {
    final shadows = File('lib/core/design/jovx_shadows.dart').readAsStringSync();
    final chrome = File('lib/core/widgets/jovx_v3_chrome.dart').readAsStringSync();
    expect(chrome, isNot(contains('JovxShadows.soft')));
    expect(chrome, isNot(contains('JovxShadows.premium')));
    expect(shadows, contains('static const card'));
    expect(shadows, contains('static const hero'));
  });
}

