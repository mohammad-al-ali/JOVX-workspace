import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/design/jovx_spacing.dart';

const homeCardCream = Color(0xFFFFF9EE);
const homeCardGold = Color(0xFFE8C66B);
const homeCardForest = Color(0xFF07543B);

String homeDailyMessage(DateTime now) {
  final syria = now.toUtc().add(const Duration(hours: 3));
  final day =
      DateTime.utc(syria.year, syria.month, syria.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  const messages = [
    'يوم جديد وتوفير أكثر',
    'اكتشف اليوم ما يناسبك عند شركائنا',
    'نقاطك ومزايا عائلتك في مكان واحد',
    'اختيارات جديدة تستحق المشاهدة',
    'بطاقتك معك، ومزاياك أقرب إليك',
    'تابع عروض شركائنا ووفر لعائلتك',
    'كل استفادة من عضويتك تصنع فرقاً',
  ];
  return messages[day % messages.length];
}

class HomeDailyGreeting extends StatefulWidget {
  final String name;
  const HomeDailyGreeting({super.key, required this.name});
  @override
  State<HomeDailyGreeting> createState() => _HomeDailyGreetingState();
}

class _HomeDailyGreetingState extends State<HomeDailyGreeting>
    with WidgetsBindingObserver {
  Timer? timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    schedule();
  }

  void schedule() {
    timer?.cancel();
    final now = DateTime.now().toUtc();
    final local = now.add(const Duration(hours: 3));
    final next = DateTime.utc(
      local.year,
      local.month,
      local.day + 1,
    ).subtract(const Duration(hours: 3));
    timer = Timer(next.difference(now), () {
      if (mounted) {
        setState(() {});
        schedule();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {});
      schedule();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final local = DateTime.now().toUtc().add(const Duration(hours: 3));
    final first = widget.name.trim().split(RegExp(r'\s+')).first;
    final hello = local.hour < 12 ? 'صباح الخير' : 'مساء الخير';
    // Body text inherits the app's original IBM font and foreground palette.
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            first.isEmpty ? 'أهلاً بك في جوفكس' : '$hello يا $first',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            homeDailyMessage(DateTime.now()),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class HomeNestedValueCard extends StatelessWidget {
  final int totalSavings, monthSavings, pointsBalance, daysRemaining;
  final bool hasActivity, loading, unavailable, stale;
  final VoidCallback? onSavingsTap, onPointsTap, onMembershipTap;
  const HomeNestedValueCard({
    super.key,
    required this.totalSavings,
    required this.monthSavings,
    required this.pointsBalance,
    required this.daysRemaining,
    required this.hasActivity,
    required this.loading,
    required this.unavailable,
    required this.stale,
    this.onSavingsTap,
    this.onPointsTap,
    this.onMembershipTap,
  });
  @override
  Widget build(BuildContext context) {
    final value = loading || unavailable
        ? '—'
        : JovxCurrency.formatSyp(totalSavings);
    final status = loading
        ? 'جار تحديث التوفير'
        : unavailable
        ? 'تعذر تحديث التوفير'
        : stale
        ? 'آخر بيانات توفير متاحة'
        : !hasActivity
        ? 'توفيرك يبدأ مع أول عملية شراء'
        : 'إجمالي توفير العائلة';
    final savings = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onSavingsTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(JovxSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.family_restroom_rounded,
                color: homeCardGold,
                size: 30,
              ),
              const SizedBox(height: 6),
              Text(
                'كم وفرت عائلتي؟',
                style: JovxTypography.title.copyWith(
                  color: homeCardCream,
                  fontSize: 19,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'مجموع الخصومات التي حصلت عليها عائلتك باستخدام البطاقة',
                style: JovxTypography.caption.copyWith(
                  color: homeCardCream.withValues(alpha: .8),
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  value,
                  textDirection: TextDirection.ltr,
                  style: JovxTypography.numericDisplay.copyWith(
                    color: homeCardCream,
                    fontSize: 36,
                  ),
                ),
              ),
              Text(
                'ل.س',
                style: JovxTypography.label.copyWith(color: homeCardCream),
              ),
              const SizedBox(height: 8),
              Text(
                status,
                style: JovxTypography.caption.copyWith(color: homeCardGold),
              ),
            ],
          ),
        ),
      ),
    );
    final points = Material(
      color: const Color(0xFFF3D47D),
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFFFFE9A0), Color(0xFFD5A639)],
          ),
        ),
        child: InkWell(
          onTap: onPointsTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.stars_rounded,
                  color: homeCardForest,
                  size: 26,
                ),
                const SizedBox(height: 8),
                Text(
                  'رصيد نقاطي',
                  textAlign: TextAlign.center,
                  style: JovxTypography.title.copyWith(
                    color: homeCardForest,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    JovxCurrency.formatNumber(
                      pointsBalance < 0 ? 0 : pointsBalance,
                    ),
                    textDirection: TextDirection.ltr,
                    style: JovxTypography.numericDisplay.copyWith(
                      color: homeCardForest,
                      fontSize: 30,
                    ),
                  ),
                ),
                Text(
                  'نقطة',
                  style: JovxTypography.label.copyWith(color: homeCardForest),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Material(
      key: const Key('home-nested-value-card'),
      color: homeCardForest,
      borderRadius: BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF08704D), homeCardForest, Color(0xFF063E2D)],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(JovxSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, c) {
                  if (c.maxWidth < 260 ||
                      MediaQuery.textScalerOf(context).scale(14) > 21) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [savings, const SizedBox(height: 12), points],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(flex: 7, child: savings),
                      const SizedBox(width: 12),
                      Expanded(flex: 4, child: points),
                    ],
                  );
                },
              ),
              const Padding(
                padding: EdgeInsets.only(top: 16, bottom: 8),
                child: Divider(color: homeCardGold, height: 1),
              ),
              InkWell(
                onTap: onMembershipTap,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 4,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_month_outlined,
                        color: homeCardGold,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          daysRemaining > 0
                              ? 'المتبقي من العضوية: $daysRemaining يوماً'
                              : 'العضوية غير مفعلة أو منتهية',
                          style: JovxTypography.label.copyWith(
                            color: homeCardCream,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_left,
                        color: homeCardGold,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
