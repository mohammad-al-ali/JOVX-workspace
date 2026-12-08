import 'dart:async';
import 'package:flutter/material.dart';

import '../../../core/widgets/jovx_brand_stats.dart';

const homeCardCream = jovxBrandCream;
const homeCardGold = jovxBrandGold;
const homeCardForest = jovxBrandForest;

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
