import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/design/jovx_colors.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_shell_strings.dart';
import 'package:jovx_flutter_clean/core/router/member_shell_scope.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_brand_panel.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_member_bar.dart';

import 'member_bar_harness.dart';

const _account = Key('member-bar-account');
const _bell = Key('member-bar-bell');

Widget _app(
  Widget home, {
  double scale = 1,
  int unread = 0,
  VoidCallback? onProfile,
  VoidCallback? onBell,
  bool scope = true,
}) {
  Widget body = home;
  if (scope) {
    body = MemberShellScope(
      openProfile: onProfile ?? () {},
      openNotifications: onBell ?? () {},
      avatarUrl: ValueNotifier<String>(''),
      unreadCount: ValueNotifier<int>(unread),
      child: home,
    );
  }
  return MaterialApp(
    theme: JovxPremiumTheme.light,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: Directionality(textDirection: TextDirection.rtl, child: child!),
    ),
    home: body,
  );
}

Color? _barColor(WidgetTester tester) {
  final box = tester.widget<AnimatedContainer>(
    find.descendant(
      of: find.byType(JovxMemberBar),
      matching: find.byType(AnimatedContainer),
    ),
  );
  return (box.decoration as BoxDecoration?)?.color;
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('without the shell scope the bar has no icons', (tester) async {
    await tester.pumpWidget(
      _app(const Scaffold(appBar: JovxMemberBar(title: 'صفحة')), scope: false),
    );
    expect(find.byKey(_account), findsNothing);
    expect(find.byKey(_bell), findsNothing);
    expect(find.text('صفحة'), findsOneWidget);
  });

  testWidgets('the icons are 40 circles with 48 touch areas and tooltips', (
    tester,
  ) async {
    var profile = 0;
    var bell = 0;
    await tester.pumpWidget(
      _app(
        const Scaffold(appBar: JovxMemberBar(title: 'صفحة')),
        onProfile: () => profile++,
        onBell: () => bell++,
      ),
    );
    expect(tester.getSize(find.byKey(_account)), const Size(40, 40));
    expect(tester.getSize(find.byKey(_bell)), const Size(40, 40));
    expect(find.byTooltip(JovxShellStrings.accountTooltip), findsOneWidget);
    expect(
      find.byTooltip(JovxShellStrings.notificationsTooltip),
      findsOneWidget,
    );

    // A tap 4 px outside the circle, inside the 48 square, still counts.
    final account = tester.getRect(find.byKey(_account));
    await tester.tapAt(account.center + const Offset(23, 0));
    expect(profile, 1, reason: 'beside the circle');
    await tester.tapAt(account.center + const Offset(0, 23));
    expect(profile, 2, reason: 'below the circle');
    final bellRect = tester.getRect(find.byKey(_bell));
    await tester.tapAt(bellRect.center + const Offset(0, 23));
    expect(bell, 1);
  });

  testWidgets('the badge shows the count, 99+ above it, nothing at zero', (
    tester,
  ) async {
    for (final (count, text) in [(0, null), (7, '7'), (120, '99+')]) {
      await tester.pumpWidget(
        _app(
          const Scaffold(appBar: JovxMemberBar(title: 'صفحة')),
          unread: count,
        ),
      );
      final badge = find.byKey(const Key('notification-bell-badge'));
      if (text == null) {
        expect(badge, findsNothing);
      } else {
        expect(
          find.descendant(of: badge, matching: find.text(text)),
          findsOneWidget,
        );
      }
    }
    // Dispose the ringing bell before the test ends.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('page actions sit between the title and the two icons', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Scaffold(
          appBar: JovxMemberBar(
            title: 'صفحة',
            actions: [
              IconButton(
                key: const Key('page-action'),
                onPressed: () {},
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
      ),
    );
    final title = tester.getRect(find.text('صفحة'));
    final action = tester.getRect(find.byKey(const Key('page-action')));
    final account = tester.getRect(find.byKey(_account));
    final bell = tester.getRect(find.byKey(_bell));
    // RTL: the account is in the right corner, then the title, then the action,
    // and the bell is leftmost.
    expect(account.center.dx, greaterThan(title.center.dx));
    expect(title.center.dx, greaterThan(action.center.dx));
    expect(action.center.dx, greaterThan(bell.center.dx));
  });

  for (final (width, scale) in [(320.0, 1.3), (320.0, 1.0), (390.0, 1.3)]) {
    testWidgets('a long title ellipsizes and nothing overflows at '
        '$width wide, text scale $scale', (tester) async {
      tester.view.physicalSize = Size(width, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _app(
          Scaffold(
            appBar: JovxMemberBar(
              title: 'عنوان طويل جدا جدا جدا جدا جدا جدا جدا جدا جدا',
              actions: [
                for (var i = 0; i < 3; i++)
                  IconButton(onPressed: () {}, icon: const Icon(Icons.refresh)),
              ],
            ),
          ),
          scale: scale,
        ),
      );
      expect(tester.takeException(), isNull);
      final text = tester.widget<Text>(find.textContaining('عنوان طويل'));
      expect(text.overflow, TextOverflow.ellipsis);
      expect(text.maxLines, 1);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('the wordmark bar of a tab has no back button', (tester) async {
    await tester.pumpWidget(_app(const Scaffold(appBar: JovxMemberBar())));
    expect(find.byType(BackButton), findsNothing);
    expect(find.text('JOVX'), findsOneWidget);
    // The wordmark is at the start: right in RTL.
    expect(tester.getRect(find.text('JOVX')).center.dx, greaterThan(195));
  });

  group('over a green head', () {
    Widget page() => Scaffold(
      body: JovxBarOverGreen(
        title: 'صفحة',
        child: ListView(
          children: [
            const JovxBrandTopPanel(child: SizedBox(height: 40)),
            for (var i = 0; i < 30; i++)
              SizedBox(height: 80, child: Text('$i')),
          ],
        ),
      ),
    );

    testWidgets('the bar is clear at rest and solid green once scrolled', (
      tester,
    ) async {
      await tester.pumpWidget(_app(page()));
      await tester.pump(const Duration(milliseconds: 300));
      expect(_barColor(tester), Colors.transparent);

      final before = tester.getRect(find.byKey(_bell));
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pump(const Duration(milliseconds: 300));
      expect(_barColor(tester), JovxColors.evergreen);
      expect(tester.getRect(find.byKey(_bell)), before);

      await tester.drag(find.byType(ListView), const Offset(0, 400));
      await tester.pump(const Duration(milliseconds: 300));
      expect(_barColor(tester), Colors.transparent);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the head keeps its height and the bar sits over its top', (
      tester,
    ) async {
      await tester.pumpWidget(_app(page()));
      final head = tester.getRect(find.byType(JovxBrandTopPanel));
      expect(head.top, 0);
      expect(head.height, jovxBrandTopPanelHeight);
      final bar = tester.getRect(find.byType(JovxMemberBar));
      expect(bar.top, 0);
      expect(bar.height, jovxMemberBarHeight);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('status bar icons stay light over the green bar', (
      tester,
    ) async {
      await tester.pumpWidget(_app(page()));
      final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find
            .descendant(
              of: find.byType(JovxMemberBar),
              matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
            )
            .first,
      );
      expect(region.value.statusBarIconBrightness, Brightness.light);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
