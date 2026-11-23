part of 'admin_operations_screen.dart';

class _OperationsHero extends StatelessWidget {
  final AdminOperationsV2Model model;
  final String role;
  final VoidCallback? onOpenPrimary;

  const _OperationsHero({
    required this.model,
    required this.role,
    required this.onOpenPrimary,
  });

  @override
  Widget build(BuildContext context) {
    final clear = model.pendingLaneCount == 0;
    final primary = model.primaryItem;
    final primaryContent = primary == null ? null : _operationContent(primary);
    return Semantics(
      container: true,
      label: clear
          ? 'مركز العمليات، كل المسارات مستقرة'
          : 'مركز العمليات، ${model.pendingLaneCount} مسارات تحتاج متابعة',
      child: AdminBrandPanel(
        padding: const EdgeInsets.all(18),
        child: Stack(
          children: [

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    const _OperationsPill(
                      text: 'مركز العمليات',
                      icon: Icons.bolt_rounded,
                      gold: true,
                    ),
                    
                    _OperationsPill(text: role, icon: Icons.badge_outlined),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  clear
                      ? 'كل المسارات مستقرة'
                      : '${model.pendingLaneCount} مسارات تحتاج متابعة',
                  style: const TextStyle(
                    color: AdminPalette.surface,
                    fontSize: 23,
                    height: 1.25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  clear
                      ? 'لا توجد عدادات تشغيل مفتوحة الآن. يمكنك مراجعة أي مسار من القائمة.'
                      : 'ابدأ بـ${primaryContent!.title} ثم انتقل إلى بقية المسارات حسب الترتيب.',
                  style: const TextStyle(
                    color: AdminPalette.onBrandMuted,
                    fontSize: 12,
                    height: 1.55,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _HeroStateMetric(
                      label: 'عاجل',
                      value: model.urgentLaneCount,
                      color: AdminPalette.onBrandDanger,
                    ),
                    const SizedBox(width: 8),
                    _HeroStateMetric(
                      label: 'متابعة',
                      value: model.followUpLaneCount,
                      color: AdminPalette.onBrandWarning,
                    ),
                    const SizedBox(width: 8),
                    _HeroStateMetric(
                      label: 'مستقر',
                      value: model.stableLaneCount,
                      color: AdminPalette.mint,
                    ),
                  ],
                ),
                if (onOpenPrimary != null) ...[
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: onOpenPrimary,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('فتح الأولوية الآن'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AdminPalette.gold,
                      foregroundColor: AdminPalette.ink,
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      textStyle: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OperationsPill extends StatelessWidget {
  final String text;
  final IconData icon;
  final bool gold;

  const _OperationsPill({
    required this.text,
    required this.icon,
    this.gold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: gold
            ? AdminPalette.gold.withValues(alpha: .16)
            : AdminPalette.surface.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(AdminRadius.pill),
        border: Border.all(
          color: gold
              ? AdminPalette.gold.withValues(alpha: .28)
              : AdminPalette.surface.withValues(alpha: .13),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: gold ? AdminPalette.gold : AdminPalette.surface),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: gold ? AdminPalette.gold : AdminPalette.surface,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStateMetric extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _HeroStateMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: AdminPalette.surface.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(AdminRadius.small),
      ),
      child: Text(
        '$label $value',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _OperationsHealthStrip extends StatelessWidget {
  final AdminOperationsHealth health;
  final DateTime? generatedAt;
  final String error;
  final VoidCallback? onRefresh;

  const _OperationsHealthStrip({
    required this.health,
    required this.generatedAt,
    required this.error,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final content = _operationsHealthContent(health);
    final description = error.isNotEmpty && health == AdminOperationsHealth.stale
        ? error
        : content.description;
    return Semantics(
      container: true,
      label: 'حالة بيانات العمليات: ${content.title}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: content.color.withValues(alpha: .07),
          borderRadius: BorderRadius.circular(AdminRadius.medium),
          border: Border.all(color: content.color.withValues(alpha: .20)),
        ),
        child: Row(
          children: [
            if (health == AdminOperationsHealth.loading)
              SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: content.color,
                ),
              )
            else
              Icon(content.icon, color: content.color, size: 21),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    content.title,
                    style: TextStyle(
                      color: content.color,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    '$description · ${_operationsFreshness(generatedAt)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AdminPalette.muted,
                      fontSize: 10,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'تحديث العمليات',
              onPressed: onRefresh,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _OperationsFilterBar extends StatelessWidget {
  final AdminOperationsFilter selected;
  final AdminOperationsV2Model model;
  final ValueChanged<AdminOperationsFilter> onSelected;

  const _OperationsFilterBar({
    required this.selected,
    required this.model,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: [
        for (final filter in AdminOperationsFilter.values)
          ChoiceChip(
            selected: selected == filter,
            onSelected: (_) => onSelected(filter),
            avatar: Icon(_filterIcon(filter), size: 16),
            label: Text('${_filterLabel(filter)} ${model.filterCount(filter)}'),
          ),
      ],
    );
  }
}

class _OperationV2Card extends StatelessWidget {
  final AdminOperationItem item;
  final VoidCallback onTap;

  const _OperationV2Card({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final content = _operationContent(item);
    final severity = _operationSeverityContent(item.severity);
    return Semantics(
      label: '${content.title}، ${item.count}، ${severity.label}',
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: InkWell(
          borderRadius: BorderRadius.circular(AdminRadius.large),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: severity.color.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(AdminRadius.medium),
                  ),
                  child: Icon(content.icon, color: severity.color, size: 24),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              content.title,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: severity.color.withValues(alpha: .09),
                              borderRadius: BorderRadius.circular(AdminRadius.pill),
                            ),
                            child: Text(
                              severity.label,
                              style: TextStyle(
                                color: severity.color,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        content.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AdminPalette.muted,
                          fontSize: 11,
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  children: [
                    Text(
                      number(item.count),
                      style: TextStyle(
                        color: severity.color,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Text(
                      'فتح',
                      style: TextStyle(
                        color: AdminPalette.muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OperationsFilterEmpty extends StatelessWidget {
  final AdminOperationsFilter filter;

  const _OperationsFilterEmpty({required this.filter});

  @override
  Widget build(BuildContext context) {
    final text = switch (filter) {
      AdminOperationsFilter.urgent => 'لا توجد مسارات عاجلة الآن.',
      AdminOperationsFilter.followUp => 'لا توجد مسارات تنتظر متابعة الآن.',
      _ => 'لا توجد مسارات ضمن هذا الفلتر.',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      decoration: BoxDecoration(
        color: AdminPalette.greenSoft,
        borderRadius: BorderRadius.circular(AdminRadius.medium),
        border: Border.all(color: AdminPalette.line),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline_rounded, color: AdminPalette.success),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

class _OperationsCountNotice extends StatelessWidget {
  const _OperationsCountNotice();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, color: AdminPalette.muted, size: 17),
        SizedBox(width: 7),
        Expanded(
          child: Text(
            'كل عداد يخص مساره فقط؛ لا يتم جمع العدادات في إجمالي واحد لأنها قد تتداخل تشغيليًا.',
            style: TextStyle(
              color: AdminPalette.muted,
              fontSize: 10,
              height: 1.45,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _OperationsLoading extends StatelessWidget {
  const _OperationsLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 14),
          Text('جارٍ تجهيز مركز العمليات...', style: TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _OperationsLoadFailure extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;

  const _OperationsLoadFailure({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, color: AdminPalette.danger, size: 42),
            const SizedBox(height: 12),
            const Text(
              'تعذر تحميل مركز العمليات',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 5),
            Text(
              message.isEmpty ? 'تحقق من الاتصال ثم أعد المحاولة.' : message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AdminPalette.muted),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => unawaited(onRetry()),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }
}

class _OperationContent {
  final String title;
  final String subtitle;
  final IconData icon;

  const _OperationContent(this.title, this.subtitle, this.icon);
}

class _OperationSeverityContent {
  final String label;
  final Color color;

  const _OperationSeverityContent(this.label, this.color);
}

class _OperationsHealthContent {
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  const _OperationsHealthContent(
    this.title,
    this.description,
    this.icon,
    this.color,
  );
}

_OperationContent _operationContent(AdminOperationItem item) {
  return switch (item.destination) {
    AdminDestinationId.supportWaiting => const _OperationContent(
        'خدمة العملاء',
        'الرسائل التي تنتظر رد فريق JOVX',
        Icons.support_agent_outlined,
      ),
    AdminDestinationId.storeOrders => const _OperationContent(
        'طلبات المتجر',
        'طلبات الشركاء المفتوحة من القبول حتى الجاهزية',
        Icons.shopping_bag_outlined,
      ),
    AdminDestinationId.groceryToday => const _OperationContent(
        'دكان الحارة',
        'طلبات اليوم المفتوحة والتجهيز والبدائل والتغليف',
        Icons.local_grocery_store_outlined,
      ),
    _ => _OperationContent(
        AdminDestinationRegistry.titleOf(item.destination),
        'افتح مساحة العمل المرتبطة',
        Icons.arrow_circle_left_outlined,
      ),
  };
}

_OperationSeverityContent _operationSeverityContent(AdminOperationSeverity severity) {
  return switch (severity) {
    AdminOperationSeverity.urgent =>
      const _OperationSeverityContent('عاجل', AdminPalette.danger),
    AdminOperationSeverity.followUp =>
      const _OperationSeverityContent('متابعة', AdminPalette.warning),
    AdminOperationSeverity.stable =>
      const _OperationSeverityContent('مستقر', AdminPalette.success),
  };
}

String _filterLabel(AdminOperationsFilter filter) => switch (filter) {
      AdminOperationsFilter.all => 'الكل',
      AdminOperationsFilter.urgent => 'عاجل',
      AdminOperationsFilter.followUp => 'متابعة',
      AdminOperationsFilter.stable => 'مستقر',
    };

IconData _filterIcon(AdminOperationsFilter filter) => switch (filter) {
      AdminOperationsFilter.all => Icons.apps_rounded,
      AdminOperationsFilter.urgent => Icons.priority_high_rounded,
      AdminOperationsFilter.followUp => Icons.schedule_rounded,
      AdminOperationsFilter.stable => Icons.check_circle_outline_rounded,
    };

_OperationsHealthContent _operationsHealthContent(AdminOperationsHealth health) {
  return switch (health) {
    AdminOperationsHealth.loading => const _OperationsHealthContent(
        'جارٍ مزامنة العمليات',
        'تبقى آخر بيانات ظاهرة حتى يكتمل التحديث',
        Icons.sync_rounded,
        AdminPalette.info,
      ),
    AdminOperationsHealth.synced => const _OperationsHealthContent(
        'بيانات العمليات متزامنة',
        'تم تحميل العدادات بنجاح',
        Icons.cloud_done_outlined,
        AdminPalette.success,
      ),
    AdminOperationsHealth.partial => const _OperationsHealthContent(
        'بعض العدادات غير مكتملة',
        'افتح المسار للتأكد قبل اتخاذ القرار',
        Icons.warning_amber_rounded,
        AdminPalette.warning,
      ),
    AdminOperationsHealth.stale => const _OperationsHealthContent(
        'نعرض آخر بيانات ناجحة',
        'فشل آخر تحديث ولم تُحذف البيانات السابقة',
        Icons.cloud_off_outlined,
        AdminPalette.warning,
      ),
    AdminOperationsHealth.unavailable => const _OperationsHealthContent(
        'بيانات العمليات غير متاحة',
        'تعذر تحميل العدادات حتى الآن',
        Icons.error_outline_rounded,
        AdminPalette.danger,
      ),
  };
}

String _operationsFreshness(DateTime? generatedAt) {
  if (generatedAt == null) return 'وقت التحديث غير متاح';
  final difference = DateTime.now().difference(generatedAt.toLocal());
  if (difference.isNegative || difference.inMinutes < 1) return 'آخر تحديث الآن';
  if (difference.inMinutes < 60) return 'آخر تحديث منذ ${difference.inMinutes} د';
  if (difference.inHours < 24) return 'آخر تحديث منذ ${difference.inHours} س';
  return 'آخر تحديث ${dateTimeText(generatedAt)}';
}
