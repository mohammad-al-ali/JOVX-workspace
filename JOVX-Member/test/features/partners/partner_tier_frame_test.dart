import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_tier_frame.dart';

Future<void> _pump(WidgetTester tester, PartnerTier tier, Size size) async {
  var tapped = 0;
  await tester.pumpWidget(
    MaterialApp(
      home: Center(
        child: SizedBox.fromSize(
          size: size,
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  key: const Key('under'),
                  onTap: () => tapped++,
                  child: const ColoredBox(color: Colors.white),
                ),
              ),
              Positioned.fill(child: PartnerTierFrame(tier: tier)),
            ],
          ),
        ),
      ),
    ),
  );
  // The frame never takes a tap meant for what is under it.
  await tester.tap(find.byKey(const Key('under')));
  expect(tapped, 1);
}

void main() {
  for (final tier in PartnerTier.values) {
    for (final size in const [Size(150, 90), Size(390, 144), Size(20, 12)]) {
      testWidgets('the ${tier.name} frame paints at $size', (tester) async {
        await _pump(tester, tier, size);
        expect(tester.takeException(), isNull);
        final frame = find.byKey(ValueKey('partner-tier-frame-${tier.name}'));
        expect(tester.getSize(frame), size);
      });
    }
  }

  testWidgets('screen readers hear the tier', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, PartnerTier.gold, const Size(150, 90));
    expect(find.bySemanticsLabel('شريك ذهبي'), findsOneWidget);
    semantics.dispose();
  });

  test('every tier has its own label', () {
    expect(
      PartnerTier.values.map(PartnerTierFrame.semanticLabel).toSet(),
      {'شريك ذهبي', 'شريك فضي', 'شريك برونزي'},
    );
  });

  test('repaints only when the tier or the radius changes', () {
    const gold = PartnerTierFramePainter(PartnerTier.gold);
    expect(gold.shouldRepaint(const PartnerTierFramePainter(PartnerTier.gold)), isFalse);
    expect(gold.shouldRepaint(const PartnerTierFramePainter(PartnerTier.silver)), isTrue);
    expect(
      gold.shouldRepaint(const PartnerTierFramePainter(PartnerTier.gold, radius: 8)),
      isTrue,
    );
  });
}
