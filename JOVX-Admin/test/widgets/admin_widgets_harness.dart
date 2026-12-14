import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';

/// Pumps [child] in the admin theme, Arabic locale, RTL like the real app.
Future<void> pumpAdmin(
  WidgetTester tester,
  Widget child, {
  TextDirection direction = TextDirection.rtl,
}) => tester.pumpWidget(
  MaterialApp(
    theme: buildAdminTheme(),
    locale: Locale(direction == TextDirection.rtl ? 'ar' : 'en'),
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('ar'), Locale('en')],
    builder: (context, app) =>
        Directionality(textDirection: direction, child: app!),
    home: child,
  ),
);
