import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_handoff_dialog.dart';

class _PopObserver extends NavigatorObserver {
  int pops = 0;
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pops++;
    super.didPop(route, previousRoute);
  }
}

void main() {
  testWidgets('focused input survives confirmation and exit animation', (tester) async {
    final observer = _PopObserver();
    String? result;
    await tester.pumpWidget(MaterialApp(
      navigatorObservers: [observer],
      home: Builder(builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () async {
            result = await showDialog<String>(
              context: context,
              builder: (_) => const PartnerHandoffDialog(cashOnPickup: true),
            );
          },
          child: const Text('open'),
        ),
      )),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final input = find.byKey(const Key('partner-handoff-code'));
    final submit = find.byKey(const Key('partner-handoff-submit'));
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.enterText(input, '12345');
    await tester.pump();
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.enterText(input, '012345');
    await tester.pump();
    // Two callbacks in the same frame must close exactly one route.
    final confirm = tester.widget<FilledButton>(submit).onPressed!;
    confirm();
    confirm();
    await tester.pump();
    expect(result, '012345');
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(observer.pops, 1);
    expect(find.byType(PartnerHandoffDialog), findsNothing);
    expect(find.text('open'), findsOneWidget);

    // A fresh dialog must not inherit the prior controller or closing state.
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(input).controller!.text, isEmpty);
    await tester.enterText(input, '123456');
    await tester.tap(find.text('رجوع'));
    await tester.pump();
    expect(result, isNull);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(observer.pops, 2);
  });

  testWidgets('system back safely dismisses a focused code field', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Builder(
      builder: (context) => Scaffold(body: TextButton(
        onPressed: () => showDialog<String>(
          context: context,
          builder: (_) => const PartnerHandoffDialog(cashOnPickup: false),
        ),
        child: const Text('open'),
      )),
    )));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '123456');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(PartnerHandoffDialog), findsNothing);
  });
}
