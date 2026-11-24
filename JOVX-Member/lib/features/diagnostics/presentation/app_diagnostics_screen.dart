
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/diagnostics/jovx_build_info.dart';
import '../../../core/diagnostics/jovx_performance_telemetry.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/app_cache.dart';
import '../../../core/storage/session_store.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_snack.dart';

class AppDiagnosticsScreen extends StatefulWidget {
  final JovxController? controller;

  const AppDiagnosticsScreen({
    super.key,
    this.controller,
  });

  @override
  State<AppDiagnosticsScreen> createState() =>
      _AppDiagnosticsScreenState();
}

class _AppDiagnosticsScreenState
    extends State<AppDiagnosticsScreen> {
  final AppCache cache = AppCache();
  final SessionStore sessions = SessionStore();

  AppCacheDiagnostics? cacheInfo;
  SessionDiagnostics? sessionInfo;

  Timer? timer;
  bool loading = true;
  bool probeBusy = false;
  String probeMessage = 'لم يتم اختبار السيرفر بعد.';
  int? probeMs;

  @override
  void initState() {
    super.initState();
    _loadLocal();
    timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (mounted) setState(() {});
      },
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> _loadLocal() async {
    if (mounted) setState(() => loading = true);

    try {
      final values = await Future.wait<dynamic>([
        cache.diagnostics(),
        sessions.diagnostics(),
      ]);

      cacheInfo = values[0] as AppCacheDiagnostics;
      sessionInfo = values[1] as SessionDiagnostics;
    } catch (_) {
      // Plugin-backed storage may be unavailable in widget tests.
      // Diagnostics must still open and show the in-memory state.
    } finally {
      loading = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _probeServer() async {
    if (probeBusy) return;

    probeBusy = true;
    probeMessage = 'جاري اختبار public-app-catalog...';
    probeMs = null;
    setState(() {});

    final stopwatch = Stopwatch()..start();

    try {
      final data = await JovxApi().function(
        JovxEndpoints.publicAppCatalog,
        method: 'GET',
      );

      final count =
          (data['partners'] as List? ?? const []).length;

      probeMs = stopwatch.elapsedMilliseconds;
      probeMessage =
          'السيرفر متصل · $count شركاء · ${probeMs}ms';
    } on JovxApiException catch (error) {
      probeMs = stopwatch.elapsedMilliseconds;
      probeMessage =
          'فشل الاختبار: ${error.code} · ${probeMs}ms';
    } catch (_) {
      probeMs = stopwatch.elapsedMilliseconds;
      probeMessage =
          'فشل اختبار الاتصال · ${probeMs}ms';
    } finally {
      probeBusy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _copyReport() async {
    await Clipboard.setData(
      ClipboardData(text: _buildReport()),
    );

    if (!mounted) return;

    showJovxSnack(context, 'تم نسخ تقرير التشخيص بدون Tokens أو بيانات حساسة.');
  }

  String _buildReport() {
    final c = widget.controller;
    final cacheData = cacheInfo;
    final sessionsData = sessionInfo;

    final lines = <String>[
      'JOVX Diagnostics ${JovxBuildInfo.label}',
      'OS=${Platform.operatingSystem}',
      'memberSession=${sessionsData?.member.exists ?? false}',
      'memberExpired=${sessionsData?.member.expired ?? false}',
      'partnerSession=${sessionsData?.partner.exists ?? false}',
      'partnerExpired=${sessionsData?.partner.expired ?? false}',
      'memberCache=${cacheData?.memberPresent ?? false}',
      'catalogCache=${cacheData?.catalogPresent ?? false}',
      'catalogFresh=${cacheData?.catalogFresh ?? false}',
      'memberLoaded=${c?.member != null}',
      'catalogLoaded=${c?.catalog != null}',
      'catalogPartners=${c?.catalog?.partners.length ?? 0}',
      'experienceLoaded=${c?.experience != null}',
      'storeLoaded=${c?.storeProducts != null}',
      'storeProducts=${c?.storeProducts?.length ?? 0}',
      'localLocation=${c?.hasLocalLocation ?? false}',
      'probe=$probeMessage',
      '--- performance ---',
      'firstFrameMs=${JovxPerformanceTelemetry.firstFrameMs ?? -1}',
      'startupElapsedMs=${JovxPerformanceTelemetry.startupElapsedMs}',
      'frames=${JovxPerformanceTelemetry.frameMetrics.count}',
      'frameAvgMs=${JovxPerformanceTelemetry.frameMetrics.averageMs.toStringAsFixed(1)}',
      'frameP95Ms=${JovxPerformanceTelemetry.frameMetrics.p95Ms.toStringAsFixed(1)}',
      'frameWorstMs=${JovxPerformanceTelemetry.frameMetrics.worstMs.toStringAsFixed(1)}',
      'framesOver32=${JovxPerformanceTelemetry.frameMetrics.over32Ms}',
      '--- cache metrics ---',
    ];

    for (final metric in JovxPerformanceTelemetry.cacheMetrics) {
      lines.add(
        '${metric.name} hit=${metric.hits} miss=${metric.misses} '
        'write=${metric.writes} error=${metric.errors} '
        'rate=${(metric.hitRate * 100).toStringAsFixed(0)}%',
      );
    }

    lines.add('--- recent performance ---');
    for (final trace in JovxPerformanceTelemetry.recent.take(30)) {
      lines.add(
        '${trace.category} ${trace.name} ${trace.outcome} '
        '${trace.durationMs}ms${trace.detail.isEmpty ? '' : ' ${trace.detail}'}',
      );
    }

    lines.add('--- recent network ---');
    for (final trace
        in JovxNetworkTelemetry.recent.take(20)) {
      lines.add(
        '${trace.kind} ${trace.target} '
        '${trace.status ?? trace.errorCode} '
        '${trace.durationMs}ms',
      );
    }

    return lines.join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final traces = JovxNetworkTelemetry.recent;
    final perfTraces = JovxPerformanceTelemetry.recent;
    final perfCaches = JovxPerformanceTelemetry.cacheMetrics;
    final frameMetrics = JovxPerformanceTelemetry.frameMetrics;
    final networkAverageMs = traces.isEmpty
        ? 0
        : traces.fold<int>(0, (sum, trace) => sum + trace.durationMs) ~/ traces.length;
    final slowNetworkCount = traces.where((trace) => trace.durationMs > 1800).length;
    final failedNetworkCount = traces.where((trace) => !trace.success).length;
    final sessionsData = sessionInfo;
    final cacheData = cacheInfo;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تشخيص التطبيق'),
        actions: [
          IconButton(
            tooltip: 'نسخ التقرير',
            onPressed: _copyReport,
            icon: const Icon(Icons.copy_all_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadLocal,
        child: ListView(
          physics:
              const AlwaysScrollableScrollPhysics(),
          padding:
              const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            _section(
              title: 'الإصدار والجهاز',
              icon: Icons.info_outline,
              children: [
                _row('JOVX', JovxBuildInfo.label),
                _row('القناة', JovxBuildInfo.channel),
                _row(
                  'النظام',
                  Platform.operatingSystem,
                ),
                _row(
                  'Dart runtime',
                  _short(Platform.version, 80),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _section(
              title: 'الجلسات',
              icon: Icons.key_outlined,
              children: loading
                  ? const [
                      Center(
                        child:
                            CircularProgressIndicator(),
                      ),
                    ]
                  : [
                      _sessionRow(
                        'جلسة العضو',
                        sessionsData?.member,
                      ),
                      _sessionRow(
                        'جلسة الشريك',
                        sessionsData?.partner,
                      ),
                    ],
            ),
            const SizedBox(height: 12),
            _section(
              title: 'الحالة داخل التطبيق',
              icon: Icons.memory_outlined,
              children: [
                _row(
                  'العضو',
                  c == null
                      ? 'غير متاح في هذا السياق'
                      : c.member != null
                          ? 'محمل'
                          : c.loggedIn
                              ? 'جلسة موجودة / البيانات لم تحمل'
                              : 'غير مسجل',
                ),
                _row(
                  'الكتالوج',
                  c?.catalog == null
                      ? 'غير محمل'
                      : '${c!.catalog!.partners.length} شركاء',
                ),
                _row(
                  'Experience',
                  c?.experience == null
                      ? 'Lazy / غير محمل'
                      : '${c!.experience!.partnerStats.length} سجل',
                ),
                _row(
                  'المتجر',
                  c?.storeProducts == null
                      ? 'Lazy / غير محمل'
                      : '${c!.storeProducts!.length} منتج',
                ),
                _row(
                  'الموقع المحلي',
                  c?.hasLocalLocation == true
                      ? 'فعال على الجهاز فقط'
                      : 'غير مفعل',
                ),
              ],
            ),
            const SizedBox(height: 12),
            _section(
              title: 'الكاش',
              icon: Icons.storage_outlined,
              children: loading
                  ? const [
                      Center(
                        child:
                            CircularProgressIndicator(),
                      ),
                    ]
                  : [
                      _row(
                        'Member cache',
                        cacheData?.memberPresent == true
                            ? '${cacheData!.memberBytes} bytes · ${_age(cacheData.memberSavedAt)}'
                            : 'فارغ',
                      ),
                      _row(
                        'Catalog cache',
                        cacheData?.catalogPresent == true
                            ? '${cacheData!.catalogBytes} bytes · ${_age(cacheData.catalogSavedAt)}'
                            : 'فارغ',
                      ),
                      _row(
                        'Catalog validity',
                        cacheData?.catalogFresh == true
                            ? 'Fresh'
                            : 'Stale / غير موجود',
                      ),
                    ],
            ),
            const SizedBox(height: 12),
            _section(
              title: 'قياس الأداء',
              icon: Icons.speed,
              children: [
                _row(
                  'أول Flutter frame',
                  JovxPerformanceTelemetry.firstFrameMs == null
                      ? 'لم يُسجل بعد'
                      : '${JovxPerformanceTelemetry.firstFrameMs}ms',
                ),
                _row(
                  'Frames',
                  '${frameMetrics.count} · avg ${frameMetrics.averageMs.toStringAsFixed(1)}ms',
                ),
                _row(
                  'P95 / Worst',
                  '${frameMetrics.p95Ms.toStringAsFixed(1)}ms / ${frameMetrics.worstMs.toStringAsFixed(1)}ms',
                ),
                _row(
                  'Jank >32ms',
                  '${frameMetrics.over32Ms} · ${(frameMetrics.over32Rate * 100).toStringAsFixed(1)}%',
                ),
                _row(
                  'Frames >50ms',
                  '${frameMetrics.over50Ms}',
                ),
                _row(
                  'API recent',
                  '${traces.length} طلب · avg ${networkAverageMs}ms',
                ),
                _row(
                  'API slow / failed',
                  '$slowNetworkCount / $failedNetworkCount',
                ),
              ],
            ),
            const SizedBox(height: 12),
            _section(
              title: 'Cache hit / miss',
              icon: Icons.cached,
              children: perfCaches.isEmpty
                  ? const [Text('لا توجد قراءات Cache مسجلة بعد.')]
                  : perfCaches.map(_cacheMetricRow).toList(),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(JovxSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'آخر قياسات الأداء',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: perfTraces.isEmpty
                              ? null
                              : () {
                                  JovxPerformanceTelemetry.clearOperational();
                                  setState(() {});
                                },
                          child: const Text('مسح القياسات'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (perfTraces.isEmpty)
                      const Text('لا توجد قياسات مسجلة في هذه الجلسة بعد.')
                    else
                      ...perfTraces.take(24).map(_perfTraceTile),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(JovxSpacing.md),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'اختبار السيرفر',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(probeMessage),
                    if (probeMs != null) ...[
                      const SizedBox(height: 6),
                      _latencyBadge(probeMs!),
                    ],
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed:
                          probeBusy ? null : _probeServer,
                      icon: probeBusy
                          ? const SizedBox.square(
                              dimension: 18,
                              child:
                                  CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(
                              Icons.network_check,
                            ),
                      label: const Text(
                        'اختبار الاتصال الآن',
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'الاختبار يدوي فقط ولا يعمل عند تشغيل التطبيق.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(JovxSpacing.md),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'آخر طلبات الشبكة',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight:
                                  FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: traces.isEmpty
                              ? null
                              : () {
                                  JovxNetworkTelemetry
                                      .clear();
                                  setState(() {});
                                },
                          child: const Text('مسح السجل'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (traces.isEmpty)
                      const Text(
                        'لا توجد Requests مسجلة في هذه الجلسة بعد.',
                      )
                    else
                      ...traces.take(20).map(
                            (trace) =>
                                _traceTile(trace),
                          ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _copyReport,
              icon: const Icon(Icons.copy_outlined),
              label: const Text(
                'نسخ تقرير التشخيص',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'التقرير لا يحتوي Access Token أو Refresh Token أو PIN.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const Divider(height: 22),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SelectableText(value),
          ),
        ],
      ),
    );
  }

  Widget _sessionRow(
    String label,
    StoredSessionDiagnostics? status,
  ) {
    if (status == null || !status.exists) {
      return _row(label, 'غير موجودة');
    }

    final text = status.expired
        ? 'منتهية'
        : status.expiresAt == null
            ? 'موجودة'
            : 'فعالة · تنتهي ${_dateTime(status.expiresAt!)}';

    return _row(label, text);
  }

  Widget _cacheMetricRow(JovxCacheMetric metric) {
    final rate = metric.reads == 0
        ? '—'
        : '${(metric.hitRate * 100).toStringAsFixed(0)}%';
    return _row(
      metric.name,
      'hit ${metric.hits} · miss ${metric.misses} · $rate · write ${metric.writes}'
      '${metric.errors == 0 ? '' : ' · error ${metric.errors}'}',
    );
  }

  Widget _perfTraceTile(JovxPerformanceTrace trace) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _latencyDot(
            trace.durationMs,
            success: trace.success || trace.outcome == 'miss' || trace.outcome == 'expired',
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${trace.category} · ${trace.name}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${trace.outcome} · ${trace.durationMs}ms · ${_time(trace.at)}'
                  '${trace.detail.isEmpty ? '' : ' · ${trace.detail}'}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _traceTile(JovxNetworkTrace trace) {
    final result = trace.errorCode.isNotEmpty
        ? trace.errorCode
        : '${trace.status ?? '—'}';

    return Padding(
      padding:
          const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          _latencyDot(
            trace.durationMs,
            success: trace.success,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  '${trace.kind} · ${trace.target}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '$result · ${trace.durationMs}ms · ${_time(trace.at)}',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _latencyBadge(int ms) {
    final label = ms <= 800
        ? 'سريع'
        : ms <= 1800
            ? 'مقبول'
            : 'بطيء';

    return Row(
      children: [
        _latencyDot(ms, success: true),
        const SizedBox(width: 7),
        Text(
          '$label · ${ms}ms',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _latencyDot(
    int ms, {
    required bool success,
  }) {
    final color = !success
        ? Theme.of(context).colorScheme.error
        : ms <= 800
            ? Colors.green
            : ms <= 1800
                ? Colors.orange
                : Colors.red;

    return Container(
      width: 11,
      height: 11,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}

String _short(String value, int max) {
  final clean =
      value.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (clean.length <= max) return clean;
  return '${clean.substring(0, max)}…';
}

String _age(DateTime? time) {
  if (time == null) return 'وقت الحفظ غير معروف';

  final diff = DateTime.now().difference(time);

  if (diff.inMinutes < 1) return 'الآن';
  if (diff.inHours < 1) {
    return 'منذ ${diff.inMinutes} دقيقة';
  }
  if (diff.inDays < 1) {
    return 'منذ ${diff.inHours} ساعة';
  }
  return 'منذ ${diff.inDays} يوم';
}

String _dateTime(DateTime value) {
  final local = value.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/'
      '${local.year} '
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}

String _time(DateTime value) {
  final local = value.toLocal();
  return '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}:'
      '${local.second.toString().padLeft(2, '0')}';
}
