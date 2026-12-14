import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/widgets/admin_common_strings.dart';
import 'package:jovx_admin_flutter/widgets/admin_error_view.dart';
import 'package:jovx_admin_flutter/widgets/admin_loading_view.dart';

import 'admin_widgets_harness.dart';

void main() {
  group('AdminLoadingView', () {
    testWidgets('shows a centred spinner with a spoken label', (tester) async {
      await pumpAdmin(tester, const Scaffold(body: AdminLoadingView()));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .semanticsLabel,
        AdminCommonStrings.loading,
      );
      expect(
        tester.getCenter(find.byType(CircularProgressIndicator)).dx,
        tester.getCenter(find.byType(Scaffold)).dx,
      );
    });
  });

  group('AdminErrorView', () {
    testWidgets('shows the message and a retry that fires once', (
      tester,
    ) async {
      var retries = 0;
      await pumpAdmin(
        tester,
        Scaffold(
          body: AdminErrorView(
            message: 'تعذر التحميل',
            onRetry: () => retries++,
          ),
        ),
      );
      expect(find.text('تعذر التحميل'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
      expect(retries, 0);

      await tester.tap(find.widgetWithText(FilledButton, 'إعادة المحاولة'));
      expect(retries, 1);
    });

    testWidgets('is RTL and the retry target is at least 48 high', (
      tester,
    ) async {
      await pumpAdmin(
        tester,
        Scaffold(
          body: AdminErrorView(message: 'x', onRetry: () {}),
        ),
      );
      expect(
        Directionality.of(tester.element(find.byType(AdminErrorView))),
        TextDirection.rtl,
      );
      expect(
        tester.getSize(find.byType(FilledButton)).height,
        greaterThanOrEqualTo(48),
      );
    });

    testWidgets('works left to right too', (tester) async {
      await pumpAdmin(
        tester,
        Scaffold(
          body: AdminErrorView(message: 'x', onRetry: () {}),
        ),
        direction: TextDirection.ltr,
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(FilledButton), findsOneWidget);
    });
  });
}
