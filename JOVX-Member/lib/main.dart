import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/app/jovx_controller.dart';
import 'core/localization/jovx_locale.dart';
import 'core/network/api_providers.dart';
import 'core/brand/jovx_mark.dart';
import 'core/diagnostics/jovx_performance_telemetry.dart';
import 'core/router/app_shell.dart';
import 'core/router/customer_home_navigation.dart';
import 'core/storage/jovx_disk_image_cache.dart';
import 'core/design/jovx_theme.dart';
import 'features/app_update/presentation/app_update_gate.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/card/data/offline_card_service.dart';
import 'features/device_unlock/data/local_auth_device_unlock.dart';
import 'features/partner_mode/presentation/partner_shell.dart';
import 'features/partner_mode/data/partner_repository.dart';
import 'features/partner_mode/services/partner_push_registration.dart';
import 'features/device_unlock/domain/device_unlock.dart';
import 'features/device_unlock/presentation/device_unlock_gate.dart';
import 'features/notifications/services/notification_push_service.dart';
import 'features/onboarding/presentation/onboarding_screen.dart';
import 'features/store/data/retired_store_data.dart';

final GlobalKey<NavigatorState> jovxNavigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  JovxPerformanceTelemetry.startStartup();
  JovxPerformanceTelemetry.startFrameTracking();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    JovxPerformanceTelemetry.markStartup('first_flutter_frame');
  });

  // Register the background entry point before Firebase starts, but do not
  // initialize Firebase on the critical path to Flutter's first frame.
  if (jovxFirebaseEnabled) {
    FirebaseMessaging.onBackgroundMessage(jovxFirebaseBackgroundHandler);
  }

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFF021C17),
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarDividerColor: Color(0xFF021C17),
    systemNavigationBarContrastEnforced: false,
  ));

  final controller = JovxController(
    offlineCard: OfflineCardService.forThisDevice(),
    onPartnerSignedIn: () async {
      await PartnerPushRegistration.instance.requestPermissionAndRegister(PartnerRepository());
    },
  );

  // First-frame rule: mount Flutter immediately. Platform chrome, local state
  // restoration, and Firebase then continue independently in the background.
  // This removes Firebase/getInitialMessage and the system-UI future from the
  // native-splash -> Flutter-frame critical path.
  JovxPerformanceTelemetry.markStartup('run_app_dispatch');
  runApp(UncontrolledProviderScope(container: appContainer, child: JovxApp(controller: controller)));

  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));

  // Build the persistent image-cache index off the UI thread. Widgets only
  // consult the resulting in-memory set, so scrolling never performs sync I/O.
  unawaited(
    JovxPerformanceTelemetry.measureAsync<void>(
      'image_cache_warmup',
      JovxDiskImageCache.warmUp,
      category: 'startup_task',
    ),
  );
  unawaited(
    JovxPerformanceTelemetry.measureAsync<void>(
      'controller_boot',
      controller.boot,
      category: 'startup_task',
    ).then((_) {
      JovxPerformanceTelemetry.markStartup('controller_ready');
      // The retired Supabase Store left a cart, a catalog copy and an address
      // on the device: remove them off the start-up path, once the sign-in
      // that names the member's own keys is known.
      unawaited(
        clearRetiredStoreData(
          memberIdentity: controller.sessions.memberIdentity,
        ),
      );
    }),
  );

  // Notification initialization now runs in parallel with controller.boot().
  // The service seeds a cold-start shell destination as soon as FCM returns
  // it; if the shell is already mounted, its normal router applies it.
  unawaited(
    JovxPerformanceTelemetry.measureAsync<void>(
      'notifications_initialize',
      () => JovxNotificationPushService.instance.initialize(
        controller: controller,
        navigatorKey: jovxNavigatorKey,
      ),
      category: 'startup_task',
    ),
  );
}

class JovxApp extends StatelessWidget {
  final JovxController controller;

  /// The phone's own security; replaced in tests.
  final DeviceUnlock deviceUnlock;

  JovxApp({
    super.key,
    required this.controller,
    DeviceUnlock? deviceUnlock,
  }) : deviceUnlock = deviceUnlock ?? LocalAuthDeviceUnlock();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<JovxAppLanguage>(
      valueListenable: controller.languageNotifier,
      builder: (context, language, _) {
        return MaterialApp(
          navigatorKey: jovxNavigatorKey,
          builder: (context, child) => CustomerHomeNavigation(
            onLogin: () async {
              if (controller.loggedIn || controller.partnerLoggedIn) await controller.logout();
              controller.leaveGuest();
              jovxNavigatorKey.currentState?.popUntil((route) => route.isFirst);
            },
            onHome: () {
              seedJovxShellTabFromNotificationPayload(const {'action': 'home'});
              if (!controller.loggedIn) controller.continueAsGuest();
              jovxAppShellKey.currentState?.selectExternalTab(0);
              jovxNavigatorKey.currentState?.popUntil((route) => route.isFirst);
            },
            child: AppUpdateGate(
              strings: JovxEntryStrings(language),
              textDirection: language.textDirection,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
          debugShowCheckedModeBanner: false,
          title: 'JOVX',
          // Kurdish entry copy is owned by JOVX. Flutter currently has no
          // built-in Kurdish Material delegate, so Material chrome uses the
          // English locale safely until the reviewed custom delegate ships.
          locale: language.materialLocale,
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: JovxPremiumTheme.lightFor(latin: language != JovxAppLanguage.ar),
          darkTheme: JovxPremiumTheme.darkFor(latin: language != JovxAppLanguage.ar),
          // Dark tokens are ready, but remain opt-in until every production
          // screen finishes the V3 migration.
          themeMode: ThemeMode.light,
          // Rebuild the root navigation gate only when routing state changes.
          // Catalog/member/points/location notifications stay inside the active
          // feature page instead of rebuilding MaterialApp -> AppShell.
          home: ValueListenableBuilder<int>(
            valueListenable: controller.appGateNotifier,
            builder: (context, _, __) => DeviceUnlockGate(
              ready: !controller.initializing,
              signedIn: controller.loggedIn || controller.partnerLoggedIn,
              device: deviceUnlock,
              onUsePin: () async {
                await controller.logout();
                controller.leaveGuest();
              },
              child: _home(language),
            ),
          ),
        );
      },
    );
  }

  Widget _home(JovxAppLanguage language) {
              if (controller.initializing) return const _FastSplash();

              if (controller.partnerLoggedIn) {
                // A partner signed in with the same phone and PIN as a member; the server
                // said which area this account belongs to.
                return Directionality(
                  textDirection: TextDirection.rtl,
                  child: PartnerShell(appController: controller),
                );
              }

              if (controller.loggedIn || controller.guest) {
                // The signed-in product is still Arabic-first in this RC.
                // Keep it RTL until every production screen and dynamic
                // content path has a reviewed translation, instead of
                // exposing a broken half-LTR experience.
                return Directionality(
                  textDirection: TextDirection.rtl,
                  child: AppShell(
                    key: jovxAppShellKey,
                    controller: controller,
                  ),
                );
              }

              if (!controller.onboardingCompleted) {
                return OnboardingScreen(controller: controller);
              }

              return Directionality(
                textDirection: language.textDirection,
                child: LoginScreen(controller: controller),
              );
  }
}

class _FastSplash extends StatelessWidget {
  const _FastSplash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            JovxMark(size: 88),
            SizedBox(height: 12),
            Text(
              'JOVX',
              style: TextStyle(
                fontSize: 42,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 14),
            SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}

