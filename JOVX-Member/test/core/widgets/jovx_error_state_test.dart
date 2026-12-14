import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/design/jovx_colors.dart';
import 'package:jovx_flutter_clean/core/design/jovx_component_metrics.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_common_strings.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_error_state.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    TextDirection direction = TextDirection.rtl,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: JovxPremiumTheme.light,
      home: Directionality(
        textDirection: direction,
        child: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      ),
    ),
  );

  const message = 'تحقق من الاتصال';

  group('every layout', () {
    for (final layout in JovxErrorLayout.values) {
      testWidgets('$layout shows icon, title and message, and retries once', (
        tester,
      ) async {
        var retries = 0;
        await pump(
          tester,
          JovxErrorState(
            layout: layout,
            title: 'تعذر التحميل',
            message: message,
            onRetry: () => retries++,
          ),
        );

        expect(find.text('تعذر التحميل'), findsOneWidget);
        expect(find.text(message), findsOneWidget);
        expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
        expect(find.text(JovxCommonStrings.retry), findsOneWidget);

        await tester.tap(find.byKey(JovxErrorState.retryKey));
        await tester.pump();
        expect(retries, 1);
      });

      testWidgets('$layout has no retry button without a callback', (
        tester,
      ) async {
        await pump(tester, JovxErrorState(layout: layout, message: message));

        expect(find.byKey(JovxErrorState.retryKey), findsNothing);
        expect(find.text(message), findsOneWidget);
      });

      testWidgets('$layout keeps the retry button off while retryEnabled is '
          'false', (tester) async {
        var retries = 0;
        await pump(
          tester,
          JovxErrorState(
            layout: layout,
            message: message,
            onRetry: () => retries++,
            retryEnabled: false,
          ),
        );

        await tester.tap(find.byKey(JovxErrorState.retryKey));
        await tester.pump();
        expect(retries, 0);
      });

      testWidgets('$layout retry button is at least 48 high', (tester) async {
        await pump(
          tester,
          JovxErrorState(layout: layout, message: message, onRetry: () {}),
        );

        expect(
          tester.getSize(find.byKey(JovxErrorState.retryKey)).height,
          greaterThanOrEqualTo(JovxComponentMetrics.touchTarget),
        );
      });
    }
  });

  group('what a screen reader gets from the plain retry button', () {
    for (final layout in JovxErrorLayout.values) {
      testWidgets('$layout: one labelled, enabled button with a tap action', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pump(
          tester,
          JovxErrorState(
            layout: layout,
            message: message,
            onRetry: () {},
            retryLabel: 'حاول مجدداً',
          ),
        );

        expect(
          tester.getSemantics(find.byKey(JovxErrorState.retryKey)),
          isSemantics(
            label: 'حاول مجدداً',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        // Only one node speaks the label.
        expect(find.bySemanticsLabel('حاول مجدداً'), findsOneWidget);
        handle.dispose();
      });

      testWidgets('$layout: disabled while a reload runs, and says so', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pump(
          tester,
          JovxErrorState(
            layout: layout,
            message: message,
            onRetry: () {},
            retryEnabled: false,
          ),
        );

        expect(
          tester.getSemantics(find.byKey(JovxErrorState.retryKey)),
          isSemantics(
            label: JovxCommonStrings.retry,
            isButton: true,
            hasEnabledState: true,
            isEnabled: false,
          ),
        );
        handle.dispose();
      });
    }
  });

  testWidgets('a custom icon and retry label replace the defaults', (
    tester,
  ) async {
    await pump(
      tester,
      JovxErrorState(
        message: message,
        onRetry: () {},
        icon: Icons.error_outline,
        retryLabel: 'مرة ثانية',
      ),
    );

    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off_outlined), findsNothing);
    expect(find.text('مرة ثانية'), findsOneWidget);
  });

  testWidgets('the icon is drawn in the error colour', (tester) async {
    await pump(tester, const JovxErrorState(message: message));

    final icon = tester.widget<Icon>(find.byIcon(Icons.cloud_off_outlined));
    expect(icon.color, JovxColors.error);
  });

  group('RTL', () {
    Future<void> banner(WidgetTester tester, TextDirection direction) => pump(
      tester,
      JovxErrorState(
        layout: JovxErrorLayout.banner,
        message: message,
        onRetry: () {},
      ),
      direction: direction,
    );

    testWidgets('in RTL the banner icon is at the right and retry at the '
        'left', (tester) async {
      await banner(tester, TextDirection.rtl);

      final icon = tester.getCenter(find.byIcon(Icons.cloud_off_outlined)).dx;
      final text = tester.getCenter(find.text(message)).dx;
      final retry = tester.getCenter(find.byKey(JovxErrorState.retryKey)).dx;
      expect(icon, greaterThan(text));
      expect(retry, lessThan(text));
    });

    testWidgets('in LTR the banner is mirrored', (tester) async {
      await banner(tester, TextDirection.ltr);

      final icon = tester.getCenter(find.byIcon(Icons.cloud_off_outlined)).dx;
      final text = tester.getCenter(find.text(message)).dx;
      final retry = tester.getCenter(find.byKey(JovxErrorState.retryKey)).dx;
      expect(icon, lessThan(text));
      expect(retry, greaterThan(text));
    });

    testWidgets('the card and page layouts centre their content', (
      tester,
    ) async {
      for (final layout in [JovxErrorLayout.card, JovxErrorLayout.page]) {
        await pump(
          tester,
          JovxErrorState(layout: layout, message: message, onRetry: () {}),
        );
        final screen = tester.getCenter(find.byType(Scaffold)).dx;
        expect(
          tester.getCenter(find.text(message)).dx,
          closeTo(screen, 1),
          reason: '$layout',
        );
        expect(
          tester.getCenter(find.byIcon(Icons.cloud_off_outlined)).dx,
          closeTo(screen, 1),
          reason: '$layout',
        );
      }
    });
  });
}
