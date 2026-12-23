import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/access/admin_capabilities.dart';
import '../../core/config/admin_config.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/theme/admin_tokens.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';
import '../renewal_contact/presentation/renewal_contact_screen.dart';
import '../renewal_contact/presentation/renewal_contact_strings.dart';
import '../wallet_topup_contact/presentation/wallet_topup_contact_screen.dart';
import '../wallet_topup_contact/presentation/wallet_topup_contact_strings.dart';
import 'oversight_v2_model.dart';
import 'programs_v2_model.dart';

class MoreScreen extends StatefulWidget {
  final AdminRepository repository;
  final AdminCapabilities capabilities;
  final AdminDestinationOpener onOpenDestination;
  final VoidCallback onLogout;
  final bool programsEnabled;

  const MoreScreen({
    super.key,
    required this.repository,
    required this.capabilities,
    required this.onOpenDestination,
    required this.onLogout,
    this.programsEnabled = true,
  });

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  Map<String, dynamic> points = const {};
  Map<String, dynamic> dailyRewards = const {};
  Map<String, dynamic> rewards = const {};
  Map<String, dynamic> ads = const {};
  Map<String, dynamic> transactions = const {};
  Map<String, dynamic> audit = const {};
  Map<String, dynamic> accountDeletions = const {};
  bool loading = true;
  bool programsHaveLoaded = false;
  bool oversightHasLoaded = false;
  int programFailedScopes = 0;
  int oversightFailedScopes = 0;
  DateTime? programsUpdatedAt;
  DateTime? oversightUpdatedAt;
  int _loadEpoch = 0;

  bool get hasProgramTools => widget.programsEnabled && widget.capabilities.hasProgramTools;
  int get requestedProgramScopes => widget.programsEnabled ? [
        AdminCapability.points,
        AdminCapability.dailyRewards,
        AdminCapability.rewards,
        AdminCapability.ads,
      ].where(widget.capabilities.allows).length : 0;

  int get requestedOversightScopes => [
        AdminCapability.transactions,
        AdminCapability.audit,
        AdminCapability.accountDeletions,
      ].where(widget.capabilities.allows).length;

  ProgramsV2Model get programsModel => ProgramsV2Model.fromResponses(
        points: points,
        dailyRewards: dailyRewards,
        rewards: rewards,
        ads: ads,
        capabilities: widget.capabilities,
        loading: loading,
        hasLoaded: programsHaveLoaded,
        failedScopes: programFailedScopes,
        requestedScopes: requestedProgramScopes,
        updatedAt: programsUpdatedAt,
      );

  OversightV2Model get oversightModel => OversightV2Model.fromResponses(
        transactions: transactions,
        audit: audit,
        accountDeletions: accountDeletions,
        capabilities: widget.capabilities,
        loading: loading,
        hasLoaded: oversightHasLoaded,
        failedScopes: oversightFailedScopes,
        requestedScopes: requestedOversightScopes,
        updatedAt: oversightUpdatedAt,
      );

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant MoreScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository ||
        oldWidget.capabilities.role != widget.capabilities.role) {
      points = const {};
      dailyRewards = const {};
      rewards = const {};
      ads = const {};
      transactions = const {};
      audit = const {};
      accountDeletions = const {};
      programsHaveLoaded = false;
      oversightHasLoaded = false;
      programFailedScopes = 0;
      oversightFailedScopes = 0;
      programsUpdatedAt = null;
      oversightUpdatedAt = null;
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    final epoch = ++_loadEpoch;
    final repository = widget.repository;
    final capabilities = widget.capabilities;
    final programRequested = widget.programsEnabled ? [
      AdminCapability.points,
      AdminCapability.dailyRewards,
      AdminCapability.rewards,
      AdminCapability.ads,
    ].where(capabilities.allows).length : 0;
    final oversightRequested = [
      AdminCapability.transactions,
      AdminCapability.audit,
      AdminCapability.accountDeletions,
    ].where(capabilities.allows).length;
    if (mounted) {
      setState(() => loading = true);
    }
    if (programRequested + oversightRequested == 0) {
      if (!mounted || epoch != _loadEpoch) {
        return;
      }
      setState(() {
        points = const {};
        dailyRewards = const {};
        rewards = const {};
        ads = const {};
        transactions = const {};
        audit = const {};
        accountDeletions = const {};
        programsHaveLoaded = true;
        oversightHasLoaded = true;
        programFailedScopes = 0;
        oversightFailedScopes = 0;
        loading = false;
      });
      return;
    }

    var programFailures = 0;
    var programSuccesses = 0;
    var oversightFailures = 0;
    var oversightSuccesses = 0;
    var nextPoints = points;
    var nextDailyRewards = dailyRewards;
    var nextRewards = rewards;
    var nextAds = ads;
    var nextTransactions = transactions;
    var nextAudit = audit;
    var nextAccountDeletions = accountDeletions;
    final reads = <Future<void>>[
      if (widget.programsEnabled && capabilities.allows(AdminCapability.points))
        () async {
          try {
            nextPoints = await repository.pointsOverview();
            programSuccesses++;
          } catch (_) {
            programFailures++;
          }
        }(),
      if (widget.programsEnabled && capabilities.allows(AdminCapability.dailyRewards))
        () async {
          try {
            nextDailyRewards = await repository.dailyRewardsOverview();
            programSuccesses++;
          } catch (_) {
            programFailures++;
          }
        }(),
      if (widget.programsEnabled && capabilities.allows(AdminCapability.rewards))
        () async {
          try {
            nextRewards = await repository.rewardsOverview();
            programSuccesses++;
          } catch (_) {
            programFailures++;
          }
        }(),
      if (widget.programsEnabled && capabilities.allows(AdminCapability.ads))
        () async {
          try {
            nextAds = await repository.adsOverview();
            programSuccesses++;
          } catch (_) {
            programFailures++;
          }
        }(),
      if (capabilities.allows(AdminCapability.transactions))
        () async {
          try {
            nextTransactions = await repository.transactions();
            oversightSuccesses++;
          } catch (_) {
            oversightFailures++;
          }
        }(),
      if (capabilities.allows(AdminCapability.audit))
        () async {
          try {
            nextAudit = await repository.audit();
            oversightSuccesses++;
          } catch (_) {
            oversightFailures++;
          }
        }(),
      if (capabilities.allows(AdminCapability.accountDeletions))
        () async {
          try {
            nextAccountDeletions = await repository.accountDeletions(
              status: 'all',
            );
            oversightSuccesses++;
          } catch (_) {
            oversightFailures++;
          }
        }(),
    ];
    await Future.wait(reads);
    if (!mounted || epoch != _loadEpoch) {
      return;
    }
    setState(() {
      points = nextPoints;
      dailyRewards = nextDailyRewards;
      rewards = nextRewards;
      ads = nextAds;
      transactions = nextTransactions;
      audit = nextAudit;
      accountDeletions = nextAccountDeletions;
      if (programRequested == 0) {
        programsHaveLoaded = true;
        programFailedScopes = 0;
      } else {
        if (programSuccesses > 0) {
          programsHaveLoaded = true;
          programsUpdatedAt = DateTime.now();
        }
        programFailedScopes = programFailures;
      }
      if (oversightRequested == 0) {
        oversightHasLoaded = true;
        oversightFailedScopes = 0;
      } else {
        if (oversightSuccesses > 0) {
          oversightHasLoaded = true;
          oversightUpdatedAt = DateTime.now();
        }
        oversightFailedScopes = oversightFailures;
      }
      loading = false;
    });
  }

  Future<void> _open(AdminRouteIntent intent) async {
    await widget.onOpenDestination(intent);
    if (widget.capabilities.hasAdvancedTools && mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final programs = programsModel;
    final oversight = oversightModel;
    final programsReady =
        !hasProgramTools || programsHaveLoaded;
    final oversightReady =
        !widget.capabilities.hasOversightTools || oversightHasLoaded;
    if (loading && (!programsReady || !oversightReady)) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: widget.capabilities.hasAdvancedTools ? _load : () async {},
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
        children: [
          if (hasProgramTools) ...[
            _ProgramsHero(
              model: programs,
              role: roleArabic(widget.capabilities.role),
              onOpenPrimary: programs.primaryItem == null
                  ? null
                  : () => unawaited(
                        _open(
                          AdminRouteIntent(
                            programs.primaryItem!.destination,
                          ),
                        ),
                      ),
            ),
            const SizedBox(height: 10),
            _ProgramsHealthStrip(
              health: programs.health,
              updatedAt: programs.updatedAt,
              onRefresh: loading ? null : () => unawaited(_load()),
            ),
            const SizedBox(height: 20),
            for (final group in ProgramsHubGroup.values)
              if (programs.itemsFor(group).isNotEmpty) ...[
                _ProgramsGroup(
                  group: group,
                  items: programs.itemsFor(group),
                  onOpen: (item) => unawaited(
                    _open(AdminRouteIntent(item.destination)),
                  ),
                ),
                const SizedBox(height: 14),
              ],
          ],
          if (widget.capabilities.hasOversightTools) ...[
            _OversightPanel(
              model: oversight,
              standalone: !hasProgramTools,
              onOpen: (item) => unawaited(_open(item.intent)),
              onRefresh: loading ? null : () => unawaited(_load()),
            ),
          ] else if (!hasProgramTools) ...[
            const AdminSectionHeader(
              title: 'الحساب والإعدادات',
              subtitle: 'لا توجد أدوات تشغيل إضافية لهذا الدور.',
            ),
          ],
          // The server enforces SUPER_ADMIN; this only hides the entry.
          if (widget.capabilities.role == 'super_admin') ...[
            const SizedBox(height: 14),
            Card(
              child: ListTile(
                key: const Key('more-renewal-contact'),
                leading: const Icon(Icons.chat_outlined),
                title: const Text(RenewalContactStrings.title),
                subtitle: const Text(RenewalContactStrings.subtitle),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const RenewalContactScreen()),
                ),
              ),
            ),
            Card(
              child: ListTile(
                key: const Key('more-wallet-topup-contact'),
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: const Text(WalletTopupContactStrings.title),
                subtitle: const Text(WalletTopupContactStrings.subtitle),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const WalletTopupContactScreen()),
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
            label: const Text('تسجيل الخروج'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              foregroundColor: AdminPalette.danger,
              side: BorderSide(
                color: AdminPalette.danger.withValues(alpha: .45),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'JOVX Admin Flutter v${AdminConfig.appVersion}+${AdminConfig.buildNumber}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: AdminPalette.muted),
          ),
        ],
      ),
    );
  }
}

class _ProgramsHero extends StatelessWidget {
  final ProgramsV2Model model;
  final String role;
  final VoidCallback? onOpenPrimary;

  const _ProgramsHero({
    required this.model,
    required this.role,
    required this.onOpenPrimary,
  });

  @override
  Widget build(BuildContext context) {
    final attention = model.attentionCount;
    return AdminBrandPanel(
        padding: const EdgeInsets.all(18),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
            children: [
              const _ProgramsPill('PROGRAMS V2', Icons.hub_outlined, true),
              
              _ProgramsPill(role, Icons.badge_outlined, false),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            attention > 0
                ? _programAttentionTitle(attention)
                : 'البرامج والتسويق تحت السيطرة',
            style: const TextStyle(color: AdminPalette.surface, fontSize: 23, height: 1.25, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(
            attention > 0
                ? 'ابدأ بالمشكلة الظاهرة، ثم راجع حالة بقية البرامج من البطاقات.'
                : 'النقاط والجوائز والحملات التسويقية في مساحة تشغيل واحدة.',
            style: const TextStyle(color: AdminPalette.onBrandMuted, fontSize: 12, height: 1.55, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ProgramsMetric('البرامج المتاحة', model.items.length, AdminPalette.surface),
              _ProgramsMetric('تعمل الآن', model.activePrograms, AdminPalette.mint),
              if (attention > 0)
                _ProgramsMetric('تحتاج متابعة', attention, AdminPalette.onBrandWarning),
            ],
          ),
          if (onOpenPrimary != null) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onOpenPrimary,
              icon: const Icon(Icons.fact_check_outlined, size: 18),
              label: const Text('فتح الأولوية الآن'),
              style: FilledButton.styleFrom(
                backgroundColor: AdminPalette.gold,
                foregroundColor: AdminPalette.ink,
                textStyle: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _programAttentionTitle(int count) {
  if (count == 1) return 'عنصر واحد يحتاج قرارك';
  if (count == 2) return 'عنصران يحتاجان قرارك';
  if (count <= 10) return '$count عناصر تحتاج قرارك';
  return '$count عنصرًا يحتاج قرارك';
}

class _ProgramsPill extends StatelessWidget {
  final String text;
  final IconData icon;
  final bool gold;
  const _ProgramsPill(this.text, this.icon, this.gold);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: gold ? AdminPalette.gold.withValues(alpha: .16) : AdminPalette.surface.withValues(alpha: .09),
          borderRadius: BorderRadius.circular(AdminRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: gold ? AdminPalette.gold : AdminPalette.surface),
            const SizedBox(width: 5),
            Text(text, style: TextStyle(color: gold ? AdminPalette.gold : AdminPalette.surface, fontSize: 10, fontWeight: FontWeight.w900)),
          ],
        ),
      );
}

class _ProgramsMetric extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _ProgramsMetric(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: AdminPalette.surface.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(AdminRadius.small),
        ),
        child: Text('$label ${number(value)}', style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w900)),
      );
}

class _ProgramsHealthStrip extends StatelessWidget {
  final ProgramsHubHealth health;
  final DateTime? updatedAt;
  final VoidCallback? onRefresh;
  const _ProgramsHealthStrip({required this.health, required this.updatedAt, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final data = _healthContent(health);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: data.color.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(AdminRadius.medium),
        border: Border.all(color: data.color.withValues(alpha: .20)),
      ),
      child: Row(
        children: [
          Icon(data.icon, color: data.color, size: 21),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data.title, style: TextStyle(color: data.color, fontSize: 12, fontWeight: FontWeight.w900)),
                Text('${data.subtitle} · ${_freshness(updatedAt)}', style: const TextStyle(color: AdminPalette.muted, fontSize: 10, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          IconButton(onPressed: onRefresh, tooltip: 'تحديث البرامج', icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
    );
  }
}

class _ProgramsGroup extends StatelessWidget {
  final ProgramsHubGroup group;
  final List<ProgramsHubItem> items;
  final ValueChanged<ProgramsHubItem> onOpen;
  const _ProgramsGroup({required this.group, required this.items, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final loyalty = group == ProgramsHubGroup.loyalty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdminSectionHeader(
          title: loyalty ? 'الولاء والجوائز' : 'التواصل والتسويق',
          subtitle: loyalty ? 'النقاط والمكافآت والسحوبات' : 'الإشعارات والإعلانات وشاهد واربح',
        ),
        const SizedBox(height: 9),
        ...items.map((item) => _ProgramCard(item: item, onTap: () => onOpen(item))),
      ],
    );
  }
}

class _ProgramCard extends StatelessWidget {
  final ProgramsHubItem item;
  final VoidCallback onTap;
  const _ProgramCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final content = _programContent(item.destination);
    final color = item.attention
        ? AdminPalette.warning
        : item.enabled
            ? AdminPalette.emerald
            : AdminPalette.muted;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: color.withValues(alpha: .10), borderRadius: BorderRadius.circular(13)),
          child: Icon(content.icon, color: color),
        ),
        title: Text(content.title, style: const TextStyle(fontWeight: FontWeight.w900)),
        subtitle: Text('${content.subtitle}\n${item.stateLabel}', maxLines: 2, overflow: TextOverflow.ellipsis),
        isThreeLine: true,
        trailing: item.count > 0
            ? Chip(label: Text(number(item.count)), visualDensity: VisualDensity.compact)
            : const Icon(Icons.chevron_left_rounded),
        onTap: onTap,
      ),
    );
  }
}

class _OversightPanel extends StatelessWidget {
  final OversightV2Model model;
  final bool standalone;
  final ValueChanged<OversightHubItem> onOpen;
  final VoidCallback? onRefresh;

  const _OversightPanel({
    required this.model,
    required this.standalone,
    required this.onOpen,
    required this.onRefresh,
  });

  bool _has(AdminDestinationId destination) =>
      model.items.any((item) => item.destination == destination);

  @override
  Widget build(BuildContext context) {
    final attention = model.attentionCount;
    final status = _oversightHealthContent(model.health);
    final foreground = standalone ? AdminPalette.surface : AdminPalette.forest;
    final secondary = standalone ? AdminPalette.onBrandMuted : AdminPalette.muted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: standalone ? AdminPalette.forest : AdminPalette.greenSoft,
            borderRadius: BorderRadius.circular(AdminRadius.large),
            border: Border.all(
              color: standalone
                  ? AdminPalette.gold.withValues(alpha: .22)
                  : AdminPalette.emerald.withValues(alpha: .14),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.privacy_tip_outlined, color: foreground),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'الرقابة والسجلات',
                      style: TextStyle(
                        color: foreground,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: status.color.withValues(alpha: standalone ? .24 : .10),
                      borderRadius: BorderRadius.circular(AdminRadius.pill),
                    ),
                    child: Text(
                      status.shortLabel,
                      style: TextStyle(
                        color: standalone ? AdminPalette.surface : status.color,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                attention > 0
                    ? '$attention طلبات خصوصية تحتاج مراجعة'
                    : 'السجل المالي والقرارات وطلبات الخصوصية واضحة.',
                style: TextStyle(
                  color: secondary,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  if (_has(AdminDestinationId.transactions))
                    _OversightMetric(
                      'عمليات حديثة',
                      model.recentTransactions,
                      standalone,
                    ),
                  if (_has(AdminDestinationId.audit))
                    _OversightMetric(
                      'أحداث إدارية',
                      model.recentAuditEvents,
                      standalone,
                    ),
                  if (_has(AdminDestinationId.accountDeletions))
                    _OversightMetric(
                      'طلبات معلقة',
                      model.pendingDeletions,
                      standalone,
                      warning: attention > 0,
                    ),
                ],
              ),
              if (model.primaryItem != null) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => onOpen(model.primaryItem!),
                  icon: const Icon(Icons.privacy_tip_outlined, size: 18),
                  label: const Text('مراجعة طلبات الحذف'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AdminPalette.gold,
                    foregroundColor: AdminPalette.ink,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(status.icon, size: 16, color: secondary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${status.subtitle} · ${_freshness(model.updatedAt)}',
                      style: TextStyle(
                        color: secondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: onRefresh,
                    tooltip: 'تحديث الرقابة',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.refresh_rounded, color: foreground),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ...model.items.map(
          (item) => _OversightCard(
            item: item,
            onTap: () => onOpen(item),
          ),
        ),
      ],
    );
  }
}

class _OversightMetric extends StatelessWidget {
  final String label;
  final int value;
  final bool dark;
  final bool warning;

  const _OversightMetric(
    this.label,
    this.value,
    this.dark, {
    this.warning = false,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: warning
              ? AdminPalette.gold.withValues(alpha: dark ? .22 : .16)
              : dark
                  ? AdminPalette.surface.withValues(alpha: .08)
                  : AdminPalette.surface,
          borderRadius: BorderRadius.circular(AdminRadius.small),
        ),
        child: Text(
          '$label ${number(value)}',
          style: TextStyle(
            color: dark ? AdminPalette.surface : AdminPalette.forest,
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
      );
}

class _OversightCard extends StatelessWidget {
  final OversightHubItem item;
  final VoidCallback onTap;

  const _OversightCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final content = _oversightContent(item.destination);
    final color = item.attention ? AdminPalette.warning : AdminPalette.emerald;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .10),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(content.icon, color: color),
        ),
        title: Text(
          content.title,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        subtitle: Text(
          '${content.subtitle}\n${item.stateLabel}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        isThreeLine: true,
        trailing: item.count > 0
            ? Chip(
                label: Text(number(item.count)),
                visualDensity: VisualDensity.compact,
              )
            : const Icon(Icons.chevron_left_rounded),
        onTap: onTap,
      ),
    );
  }
}

({String title, String subtitle, IconData icon}) _programContent(
  AdminDestinationId destination,
) => switch (destination) {
  AdminDestinationId.points => (title: 'النقاط والمهمات', subtitle: 'الاقتصاد والحملات والمهمات والتمويل', icon: Icons.stars_outlined),
  AdminDestinationId.dailyRewards => (title: 'امسح واربح', subtitle: 'الجاهزية والجوائز اليومية والمخزون', icon: Icons.auto_awesome),
  AdminDestinationId.rewards => (title: 'السحوبات والجوائز', subtitle: 'الدورات والجوائز والفائزون', icon: Icons.emoji_events_outlined),
  AdminDestinationId.notifications => (title: 'الإشعارات', subtitle: 'رسالة لكل الأعضاء أو كل الشركاء وسجل ما أُرسل', icon: Icons.notifications_active_outlined),
  AdminDestinationId.ads => (title: 'الإعلانات وشاهد واربح', subtitle: 'الحملات والدفع والإطلاق المضبوط', icon: Icons.campaign_outlined),
  _ => (title: 'برنامج', subtitle: '', icon: Icons.apps_outlined),
};

({String title, String subtitle, IconData icon, Color color}) _healthContent(
  ProgramsHubHealth health,
) => switch (health) {
  ProgramsHubHealth.loading => (title: 'جارٍ تحديث البرامج', subtitle: 'تبقى آخر بيانات ناجحة ظاهرة', icon: Icons.sync, color: AdminPalette.emerald),
  ProgramsHubHealth.synced => (title: 'بيانات البرامج متزامنة', subtitle: 'حالة البرامج والحملات محدثة', icon: Icons.verified_outlined, color: AdminPalette.success),
  ProgramsHubHealth.partial => (title: 'بعض البرامج غير متاحة', subtitle: 'أعد التحديث قبل اتخاذ قرار شامل', icon: Icons.info_outline, color: AdminPalette.warning),
  ProgramsHubHealth.stale => (title: 'تعذر تحديث البرامج', subtitle: 'المعروض هو آخر تحميل ناجح', icon: Icons.history, color: AdminPalette.warning),
  ProgramsHubHealth.unavailable => (title: 'بيانات البرامج غير متاحة', subtitle: 'تحقق من الاتصال وأعد المحاولة', icon: Icons.cloud_off_outlined, color: AdminPalette.danger),
};

({String title, String subtitle, IconData icon}) _oversightContent(
  AdminDestinationId destination,
) => switch (destination) {
  AdminDestinationId.transactions => (
      title: 'العمليات المالية',
      subtitle: 'أحدث عمليات الخصم والتوفير المسجلة',
      icon: Icons.receipt_long_outlined,
    ),
  AdminDestinationId.audit => (
      title: 'سجل التدقيق',
      subtitle: 'تاريخ قرارات الإدارة والتغييرات الحساسة',
      icon: Icons.history_outlined,
    ),
  AdminDestinationId.accountDeletions => (
      title: 'طلبات حذف الحساب',
      subtitle: 'طابور الخصوصية وحالة معالجة الطلبات',
      icon: Icons.person_remove_outlined,
    ),
  _ => (
      title: 'سجل إداري',
      subtitle: '',
      icon: Icons.privacy_tip_outlined,
    ),
};

({String shortLabel, String subtitle, IconData icon, Color color})
    _oversightHealthContent(OversightHubHealth health) => switch (health) {
  OversightHubHealth.loading => (
      shortLabel: 'جارٍ التحديث',
      subtitle: 'تبقى آخر بيانات ناجحة ظاهرة',
      icon: Icons.sync,
      color: AdminPalette.info,
    ),
  OversightHubHealth.synced => (
      shortLabel: 'متزامنة',
      subtitle: 'بيانات الرقابة محدثة',
      icon: Icons.verified_outlined,
      color: AdminPalette.success,
    ),
  OversightHubHealth.partial => (
      shortLabel: 'جزئية',
      subtitle: 'بعض السجلات غير متاحة',
      icon: Icons.info_outline,
      color: AdminPalette.warning,
    ),
  OversightHubHealth.stale => (
      shortLabel: 'قديمة',
      subtitle: 'المعروض هو آخر تحميل ناجح',
      icon: Icons.history,
      color: AdminPalette.warning,
    ),
  OversightHubHealth.unavailable => (
      shortLabel: 'غير متاحة',
      subtitle: 'تعذر تحميل بيانات الرقابة',
      icon: Icons.cloud_off_outlined,
      color: AdminPalette.danger,
    ),
};

String _freshness(DateTime? value) {
  if (value == null) {
    return 'لم يكتمل التحديث بعد';
  }
  final delta = DateTime.now().difference(value);
  if (delta.inMinutes < 1) {
    return 'الآن';
  }
  if (delta.inMinutes < 60) {
    return 'قبل ${delta.inMinutes} د';
  }
  return 'قبل ${delta.inHours} س';
}
