import 'package:flutter/material.dart';
import '../domain/partner_models.dart';
import 'partner_visual.dart';
import '../../../core/design/jovx_spacing.dart';

class PartnerPointsHero extends StatelessWidget {
  const PartnerPointsHero({
    super.key,
    required this.snapshot,
    required this.loading,
    required this.error,
    required this.onTopup,
  });
  final Map<String, dynamic>? snapshot;
  final bool loading;
  final String error;
  final VoidCallback? onTopup;

  @override
  Widget build(BuildContext context) {
    final balance = (snapshot?['wallets'] as List? ?? const [])
        .whereType<Map>()
        .fold<int>(
          0,
          (sum, w) => sum + ((w['balance_points'] as num?)?.toInt() ?? 0),
        );
    return Container(
      key: const Key('partner-points-hero'),
      padding: const EdgeInsets.all(JovxSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF083D2B), Color(0xFF137638), Color(0xFF89703D)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B5439).withValues(alpha: .18),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.stars_rounded, color: Color(0xFFFFD88C), size: 32),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'رصيد نقاطي',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (loading)
            const LinearProgressIndicator(
              color: Color(0xFFFFD88C),
              backgroundColor: Colors.white24,
            ),
          const SizedBox(height: 8),
          Text(
            snapshot == null
                ? (loading ? 'جارٍ تحميل الرصيد…' : 'الرصيد غير متاح')
                : '$balance نقطة',
            style: TextStyle(
              color: Colors.white,
              fontSize: snapshot == null ? 20 : 36,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'نقاط تمنحها لزبائنك عند شراء منتجاتك',
            style: TextStyle(color: Color(0xFFE2EEE5)),
          ),
          if (error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '$error قد يكون الرصيد المعروض غير محدث.',
                style: const TextStyle(color: Color(0xFFFFE1AF)),
              ),
            ),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const Key('partner-topup'),
            onPressed: onTopup,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFF3CF89),
              foregroundColor: const Color(0xFF123E2B),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
            icon: const Icon(Icons.add_circle_outline),
            label: const Text(
              'شحن المحفظة بالنقاط',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class PartnerActivityPanel extends StatelessWidget {
  const PartnerActivityPanel({
    super.key,
    required this.data,
    required this.loading,
    required this.error,
    required this.onRetry,
    this.totalViews,
  });
  final Map<String, dynamic>? data;
  final bool loading;
  final String error;
  final VoidCallback onRetry;
  final int? totalViews;
  static const dayNames = [
    'السبت',
    'الأحد',
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
  ];

  @override
  Widget build(BuildContext context) {
    final current = data;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'حصاد هذا الأسبوع',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          current == null
              ? 'السبت — الجمعة · توقيت سورية'
              : '${current['week_start']} — ${current['week_end']} · توقيت سورية',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: LinearProgressIndicator(),
          ),
        if (error.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(JovxSpacing.sm),
              child: Column(
                children: [
                  Text(error),
                  if (current != null)
                    const Text('الأرقام المعروضة من آخر تحديث ناجح.'),
                  TextButton(
                    onPressed: onRetry,
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            ),
          ),
        if (current != null) ...[
          const SizedBox(height: 16),
          PartnerMetricGrid(
            children: [
              _metric(
                context,
                'عمليات الشراء',
                '${current['sales']}',
                Icons.receipt_long_outlined,
              ),
              _metric(
                context,
                'أعضاء اشتروا',
                '${current['buyers']}',
                Icons.people_outline,
              ),
              _metric(
                context,
                'مشاهدات المنتجات',
                '${current['views']}',
                Icons.visibility_outlined,
              ),
              _metric(
                context,
                'نقاط مُنحت للزبائن',
                '${current['points']}',
                Icons.stars_outlined,
              ),
            ],
          ),
          const SizedBox(height: 12),
          PartnerMetricCard(
            label: 'قيمة مبيعات الأسبوع',
            value: formatSyp((current['revenue_syp'] as num?)?.toInt() ?? 0),
            icon: Icons.payments_outlined,
            emphasis: true,
          ),
          const SizedBox(height: 20),
          const Text(
            'نشاطك يومًا بيوم',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          ...((current['days'] as List? ?? const []).indexed.map((entry) {
            final day = entry.$2 as Map;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dayNames[entry.$1 % 7],
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '${day['date']}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: Text(
                        '${day['sales']} شراء\n${day['views']} مشاهدة',
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
              ),
            );
          })),
        ],
        if (totalViews != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text('إجمالي مشاهدات منتجاتك منذ البداية: $totalViews'),
          ),
        const SizedBox(height: 6),
        const Text(
          'المشاهدة تُحسب عند فتح المنتج، وقد يشاهده الزبون أكثر من مرة.',
          style: TextStyle(fontSize: 12, color: Color(0xFF63746A)),
        ),
      ],
    );
  }

  Widget _metric(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) => PartnerMetricCard(label: label, value: value, icon: icon);
}
