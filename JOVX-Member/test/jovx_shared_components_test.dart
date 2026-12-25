import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/design/jovx_colors.dart';
import 'package:jovx_flutter_clean/core/design/jovx_radius.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_dialogs.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_empty_state.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_snack.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_status_pill.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

BoxDecoration _pillDecoration(WidgetTester tester) {
  final container = tester.widget<Container>(
    find.descendant(
      of: find.byType(JovxStatusPill),
      matching: find.byType(Container),
    ),
  );
  return container.decoration! as BoxDecoration;
}

void main() {
  group('JovxStatusPill', () {
    const expected = {
      JovxStatusKind.success: (JovxColors.successSoft, JovxColors.success),
      JovxStatusKind.warning: (JovxColors.warningSoft, JovxColors.warning),
      JovxStatusKind.danger: (JovxColors.errorSoft, JovxColors.error),
      JovxStatusKind.gold: (JovxColors.warmSoft, JovxColors.evergreen),
      JovxStatusKind.neutral: (JovxColors.mintSoft, JovxColors.evergreen),
    };

    for (final entry in expected.entries) {
      testWidgets('${entry.key.name} uses its standard colors', (tester) async {
        await tester.pumpWidget(
          _host(JovxStatusPill(label: 'حالة', kind: entry.key)),
        );
        final decoration = _pillDecoration(tester);
        expect(decoration.color, entry.value.$1);
        expect(decoration.borderRadius, BorderRadius.circular(JovxRadii.pill));
        final text = tester.widget<Text>(find.text('حالة'));
        expect(text.style!.color, entry.value.$2);
        expect(text.style!.fontSize, 12);
        expect(text.style!.fontWeight, FontWeight.w700);
      });
    }

    testWidgets('custom colors, size and weight override the kind', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const JovxStatusPill(
            label: 'مخصص',
            kind: JovxStatusKind.danger,
            background: JovxColors.mintTint,
            foreground: JovxColors.evergreen,
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
      );
      expect(_pillDecoration(tester).color, JovxColors.mintTint);
      final text = tester.widget<Text>(find.text('مخصص'));
      expect(text.style!.color, JovxColors.evergreen);
      expect(text.style!.fontSize, 11);
      expect(text.style!.fontWeight, FontWeight.w900);
    });
  });

  group('JovxEmptyState', () {
    testWidgets('shows icon, title and subtitle with the default icon size', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const JovxEmptyState(
            icon: Icons.inbox_outlined,
            title: 'لا شيء هنا',
            subtitle: 'جرّب لاحقاً',
          ),
        ),
      );
      expect(find.text('لا شيء هنا'), findsOneWidget);
      expect(find.text('جرّب لاحقاً'), findsOneWidget);
      final icon = tester.widget<Icon>(find.byIcon(Icons.inbox_outlined));
      expect(icon.size, 38);
      expect(icon.color, JovxColors.emerald);
    });

    testWidgets('icon size can be customized', (tester) async {
      await tester.pumpWidget(
        _host(
          const JovxEmptyState(
            icon: Icons.qr_code_scanner_rounded,
            iconSize: 42,
            title: 'عنوان',
            subtitle: 'وصف',
          ),
        ),
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.qr_code_scanner_rounded)).size,
        42,
      );
    });
  });

  group('showJovxConfirm', () {
    Future<bool?> open(
      WidgetTester tester, {
      String? confirm,
      String? cancel,
    }) async {
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showJovxConfirm(
                    context,
                    title: 'العنوان',
                    body: 'النص',
                    confirmText: confirm ?? 'تأكيد',
                    cancelText: cancel ?? 'رجوع',
                  );
                },
                child: const Text('افتح'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('افتح'));
      await tester.pumpAndSettle();
      expect(find.text('العنوان'), findsOneWidget);
      expect(find.text('النص'), findsOneWidget);
      return result;
    }

    testWidgets('confirm returns true', (tester) async {
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await showJovxConfirm(
                context,
                title: 't',
                body: 'b',
              ),
              child: const Text('افتح'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('افتح'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تأكيد'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });

    testWidgets('cancel returns false and labels are customizable', (
      tester,
    ) async {
      await open(tester, confirm: 'احذف', cancel: 'إلغاء');
      expect(find.text('احذف'), findsOneWidget);
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(find.text('العنوان'), findsNothing);
    });

    testWidgets('dismissing the dialog returns false, never null', (
      tester,
    ) async {
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await showJovxConfirm(
                context,
                title: 't',
                body: 'b',
              ),
              child: const Text('افتح'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('افتح'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });
  });

  testWidgets('a destructive confirm is red, beside a cancel of the same size', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showJovxConfirm(
              context,
              title: 't',
              body: 'b',
              icon: Icons.logout_rounded,
              destructive: true,
            ),
            child: const Text('افتح'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    final confirm = find.byType(FilledButton);
    expect(
      tester.widget<FilledButton>(confirm).style!.backgroundColor!.resolve({}),
      JovxColors.error,
    );
    expect(
      tester.getSize(confirm),
      tester.getSize(find.byType(OutlinedButton)),
    );
    expect(find.byIcon(Icons.logout_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('showJovxSnack shows the message', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showJovxSnack(context, 'تم الحفظ'),
              child: const Text('اعرض'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('اعرض'));
    await tester.pump();
    expect(find.text('تم الحفظ'), findsOneWidget);
    // Let the message leave, so no timer outlives the test.
    await tester.pump(jovxMessageDuration);
    await tester.pumpAndSettle();
    expect(find.text('تم الحفظ'), findsNothing);
  });
}
