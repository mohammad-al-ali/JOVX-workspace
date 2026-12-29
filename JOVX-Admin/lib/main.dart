import 'package:flutter/services.dart';
import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import 'core/brand/admin_brand_mark.dart';
import 'core/diagnostics/admin_performance_telemetry.dart';
import 'core/network/api_providers.dart';
import 'core/theme/admin_theme.dart';
import 'data/admin_repository.dart';
import 'features/app_update/presentation/app_update_gate.dart';
import 'features/app_update/presentation/app_update_strings.dart';
import 'features/admin_notifications/admin_notifications_providers.dart';
import 'features/auth/admin_auth_providers.dart';
import 'features/device_unlock/data/local_auth_device_unlock.dart';
import 'features/device_unlock/domain/device_unlock.dart';
import 'features/device_unlock/presentation/device_unlock_gate.dart';
import 'features/auth/admin_login_screen.dart';
import 'features/auth/data/admin_auth_repository.dart';
import 'features/notifications/admin_push_service.dart';
import 'features/shell/admin_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AdminPerformanceTelemetry.startStartup();
  AdminPerformanceTelemetry.startFrameTracking();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    AdminPerformanceTelemetry.markStartup('first_flutter_frame');
  });
  FirebaseMessaging.onBackgroundMessage(jovxAdminFirebaseBackgroundHandler);

  // First-frame rule: mount Flutter before waiting on Firebase/network work.
  // Push initialization continues asynchronously and is concurrency-safe.
  AdminPerformanceTelemetry.markStartup('run_app_dispatch');
  runApp(const ProviderScope(child: JovxAdminApp()));
  unawaited(AdminPushService.instance.initialize());
}

class JovxAdminApp extends StatelessWidget {
  const JovxAdminApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'JOVX Admin',
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildAdminTheme(),
      // Over every route, and before login: the update check is a public endpoint.
      builder: (context, child) => AppUpdateGate(
        strings: const AppUpdateStrings(),
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const AdminRoot(),
    );
  }
}

class AdminRoot extends ConsumerStatefulWidget {
  final AdminRepository? repository;

  /// The phone's own security; replaced in tests.
  final DeviceUnlock? deviceUnlock;
  const AdminRoot({super.key, this.repository, this.deviceUnlock});
  @override
  ConsumerState<AdminRoot> createState() => _AdminRootState();
}

class _AdminRootState extends ConsumerState<AdminRoot> {
  late final AdminRepository repository =
      widget.repository ?? AdminRepository();
  late final AdminAuthRepository auth = ref.read(adminAuthRepositoryProvider);
  late final DeviceUnlock deviceUnlock =
      widget.deviceUnlock ?? LocalAuthDeviceUnlock();
  AdminLoginResult? login;
  bool loading = true;
  String error = '';
  int authEpoch = 0;
  bool signingOut = false;

  @override
  void initState() {
    super.initState();
    bootstrap();
  }

  /// The session is really over: sign-in shows at once, not the «could not check» page.
  bool sessionEnded = false;

  /// The Spring server could not refresh the session: back to sign-in.
  void _sessionExpired() {
    if (!mounted || login == null) return;
    authEpoch++;
    Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
    setState(() {
      login = null;
      loading = false;
      sessionEnded = true;
      error = 'انتهت جلسة الإدارة. سجّل الدخول من جديد.';
    });
  }

  Future<void> bootstrap() async {
    sessionEnded = false;
    final epoch = ++authEpoch;
    if (mounted)
      setState(() {
        loading = true;
        error = '';
      });
    final stopwatch = Stopwatch()..start();
    try {
      final identity = await auth.restore();
      if (!mounted || epoch != authEpoch) return;
      // The dashboard overview still comes from the legacy console, which no
      // longer has a session: it starts empty.
      login = identity == null
          ? null
          : AdminLoginResult(identity: identity, overview: const {});
      if (login != null) {
        unawaited(AdminPushService.instance.register(ref.read(adminNotificationsRepositoryProvider)));
      }
    } on ApiFailure catch (e) {
      if (epoch == authEpoch) {
        error = e.isNetwork
            ? 'تعذر الاتصال بالشبكة.'
            : 'تعذر استعادة جلسة الإدارة.';
      }
    } catch (_) {
      if (epoch == authEpoch) error = 'تعذر استعادة جلسة الإدارة.';
    } finally {
      AdminPerformanceTelemetry.recordDuration(
        'startup',
        'admin_bootstrap',
        stopwatch.elapsedMilliseconds,
        outcome: error.isEmpty ? 'ok' : 'error',
      );
      AdminPerformanceTelemetry.markStartup('controller_ready');
      if (mounted && epoch == authEpoch) setState(() => loading = false);
    }
  }

  Future<void> logout() async {
    if (signingOut) return;
    signingOut = true;
    authEpoch++;
    // This phone stops hearing about the account before its session ends.
    try {
      await AdminPushService.instance.unregister().timeout(const Duration(seconds: 3));
    } catch (_) {}
    try {
      final clearing = auth.signOut();
      if (mounted) {
        Navigator.of(
          context,
          rootNavigator: true,
        ).popUntil((route) => route.isFirst);
        setState(() {
          login = null;
          error = '';
          loading = false;
        });
      }
      await clearing;
    } catch (_) {
      if (mounted)
        setState(
          () => error = 'تعذر حذف الجلسة المحفوظة. أعد محاولة تسجيل الخروج.',
        );
    } finally {
      signingOut = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(sessionExpiredProvider, (_, _) => _sessionExpired());
    // A session restored from storage opens only with the phone's own security.
    return DeviceUnlockGate(
      ready: !loading,
      signedIn: login != null,
      device: deviceUnlock,
      onUsePin: logout,
      child: _content(context),
    );
  }

  Widget _content(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AdminBrandMark(size: 88),
              SizedBox(height: 20),
              CircularProgressIndicator(),
            ],
          ),
        ),
      );
    }
    if (login == null && error.isNotEmpty && !sessionEnded) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_outlined, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'تعذر التحقق من جلسة الدخول',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'لم يتم تسجيل خروجك. تحقق من الاتصال ثم أعد المحاولة.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(error, textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: bootstrap,
                    child: const Text('إعادة المحاولة'),
                  ),
                  TextButton(
                    onPressed: () async {
                      await logout();
                    },
                    child: const Text('تسجيل الخروج من هذا الجهاز'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    if (login == null) {
      return Column(
        children: [
          if (error.isNotEmpty)
            Material(
              color: Theme.of(context).colorScheme.errorContainer,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(error, textAlign: TextAlign.center),
                ),
              ),
            ),
          Expanded(
            child: AdminLoginScreen(
              auth: auth,
              onLoggedIn: (value) {
                unawaited(AdminPushService.instance.register(ref.read(adminNotificationsRepositoryProvider)));
                setState(() {
                  login = value;
                  error = '';
                });
              },
            ),
          ),
        ],
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || signingOut) return;
        await SystemNavigator.pop();
      },
      child: AdminShell(
        repository: repository,
        identity: login!.identity,
        initialOverview: login!.overview,
        onLogout: logout,
      ),
    );
  }
}
