import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_get_card_strings.dart';
import 'package:jovx_flutter_clean/features/points_banner/domain/points_banner.dart';
import 'package:jovx_flutter_clean/features/points_banner/presentation/points_banner_slot.dart';

import 'points_banner_fakes.dart';

void main() {
  Future<void> mount(
    WidgetTester tester, {
    required PointsBannerRepository repo,
    bool family = false,
    Future<bool> Function(Uri)? open,
    String? phone = '+963 944 000 111',
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (c, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: Scaffold(
          body: PointsBannerSlot(
            familyMember: family,
            repository: repo,
            cardContact: FakeCardContact(phone),
            openWhatsApp: open ?? (_) async => true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the holder sees title and text without the button', (
    tester,
  ) async {
    await mount(tester, repo: FakePointsBannerRepository(banner: sampleBanner));
    expect(find.text('عرض الشهر'), findsOneWidget);
    expect(find.text('نص البانر'), findsOneWidget);
    expect(find.byKey(PointsBannerSlot.buttonKey), findsNothing);
  });

  testWidgets(
    'the family member sees the button and it opens WhatsApp with the message',
    (tester) async {
      Uri? opened;
      await mount(
        tester,
        repo: FakePointsBannerRepository(banner: sampleBanner),
        family: true,
        open: (u) async {
          opened = u;
          return true;
        },
      );
      expect(find.text(JovxGetCardStrings.button), findsOneWidget);
      await tester.tap(find.byKey(PointsBannerSlot.buttonKey));
      await tester.pumpAndSettle();
      expect(opened?.host, 'wa.me');
      expect(opened?.path, '/963944000111');
      expect(opened?.queryParameters['text'], JovxGetCardStrings.familyMessage);
    },
  );

  testWidgets('a hidden banner shows nothing, not even the button', (
    tester,
  ) async {
    await mount(tester, repo: FakePointsBannerRepository(), family: true);
    expect(find.byKey(PointsBannerSlot.bannerKey), findsNothing);
    expect(find.byKey(PointsBannerSlot.buttonKey), findsNothing);
  });

  testWidgets('an error shows nothing', (tester) async {
    await mount(
      tester,
      repo: FakePointsBannerRepository(failure: Exception('x')),
      family: true,
    );
    expect(find.byKey(PointsBannerSlot.bannerKey), findsNothing);
  });

  testWidgets('a failed WhatsApp opening says so', (tester) async {
    await mount(
      tester,
      repo: FakePointsBannerRepository(banner: sampleBanner),
      family: true,
      phone: null,
    );
    await tester.tap(find.byKey(PointsBannerSlot.buttonKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('تعذر فتح واتساب'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
