import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('login normalizes credentials and ignores results after disposal', () {
    final source =
        File('lib/features/auth/admin_login_screen.dart').readAsStringSync();

    expect(source, contains('final normalizedIdentifier = identifier.text.trim();'));
    expect(source, contains('final normalizedPin = pin.text.trim();'));
    expect(source, contains('if (!mounted) return;'));
    expect(
      source,
      contains('if (mounted) setState(() => error = signInErrorText(e.reason));'),
    );
  });

  test('awaited dialogs and pickers guard state mutations', () {
    final members =
        File('lib/features/members/members_screen.dart').readAsStringSync();
    final notifications = File(
      'lib/features/notifications/notifications_admin_screen.dart',
    ).readAsStringSync();
    final offer = File(
      'lib/features/partners/partner_offer_editor_screen.dart',
    ).readAsStringSync();
    final product = File(
      'lib/features/store/jovx_product_editor_screen.dart',
    ).readAsStringSync();

    expect(members, contains('if (!ok || !mounted) return;'));
    expect(
      RegExp(r'\|\| !mounted\) return;').allMatches(notifications).length,
      greaterThanOrEqualTo(5),
    );
    expect(
      RegExp(r'value == null \|\| !mounted').allMatches(offer).length,
      2,
    );
    expect(product, contains('if (!saved || !mounted) return;'));
    expect(product, contains('path.isEmpty || !mounted'));
  });

  test('version metadata and release gates are synchronized', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final config =
        File('lib/core/config/admin_config.dart').readAsStringSync();
    final preinstall =
        File('PREINSTALL_GATE_WINDOWS.ps1').readAsStringSync();
    final release = File('RELEASE_GATE_WINDOWS.ps1').readAsStringSync();

    expect(pubspec, contains('version: 0.12.74+195'));
    expect(config, contains("appVersion = '0.12.74'"));
    expect(config, contains('buildNumber = 195'));
    expect(preinstall, contains(r'$ExpectedVersion = "0.12.74+195"'));
    expect(release, contains(r'version:\s*0\.12\.74\+195'));
    expect(release, contains('JOVX-Admin-v0.12.74+195-release.aab'));
  });
}
