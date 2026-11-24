import '../records/source_records_screen.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/network/admin_api.dart';
import '../../core/theme/admin_tokens.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';
import 'member_management_v2_model.dart';
import 'membership_invite_dialog.dart';
import 'renewal_review_screen.dart';

class MembersScreen extends StatefulWidget {
  const MembersScreen({
    super.key,
    required this.repository,
    this.canWrite = false,
    this.canReview = false,
    this.recordsOnly = false,
  });
  final AdminRepository repository;
  final bool canWrite, canReview;
  final bool recordsOnly;
  @override
  State<MembersScreen> createState() => MembersScreenState();
}

class MembersScreenState extends State<MembersScreen> {
  final search = TextEditingController();
  List<Map<String, dynamic>> rows = [];
  bool loading = true, hasMore = false;
  String error = '', filter = 'all', loadedKey = '';
  int revision = 0;
  Timer? debounce;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> load({bool more = false}) async {
    if (!mounted) return;
    debounce?.cancel();
    if (more && loading) return;
    final request = ++revision, query = search.text.trim(), status = filter;
    final key = '$query|$status';
    setState(() {
      loading = true;
      error = '';
      if (loadedKey != key) {
        rows = [];
        hasMore = false;
      }
    });
    try {
      final data = await widget.repository.searchMembers(
        query: query,
        status: status,
        offset: more ? rows.length : 0,
      );
      if (!mounted || request != revision) return;
      final fresh = mapList(data['rows']);
      final ids = rows.map((r) => r['id']).toSet();
      setState(() {
        rows = more
            ? [...rows, ...fresh.where((r) => ids.add(r['id']))]
            : fresh;
        hasMore = data['has_more'] == true;
        loadedKey = key;
      });
    } on AdminApiException catch (e) {
      if (mounted && request == revision) error = adminErrorText(e);
    } catch (_) {
      if (mounted && request == revision) error = 'تعذر تحميل الأعضاء.';
    } finally {
      if (mounted && request == revision) setState(() => loading = false);
    }
  }

  void searchChanged(String value) {
    // Immediately invalidate an older result even during the debounce window.
    revision++;
    setState(() {
      loading = true;
      rows = [];
      hasMore = false;
    });
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 350), load);
  }

  Future<void> details(Map<String, dynamic> row) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => widget.recordsOnly
          ? SourceRecordsScreen.member(widget.repository, s(row['id']), s(mapOf(row['profile'])['full_name'], s(row['full_name'], 'عضو')))
          : MemberDetailsScreen(
          repository: widget.repository,
          membershipId: s(row['id']),
          canWrite: widget.canWrite,
          canReview: widget.canReview,
        ),
      ),
    );
    if (mounted) await load();
  }

  @override
  Widget build(BuildContext context) {
    final duplicates = memberDuplicateCounts(rows);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: TextField(
            controller: search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => load(),
            onChanged: searchChanged,
            decoration: InputDecoration(
              labelText: 'الاسم، الهاتف أو رقم العضوية',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'مسح البحث',
                      onPressed: () {
                        search.clear();
                        load();
                      },
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final entry in const {
                'all': 'الكل',
                'active': 'فعالة',
                'suspended': 'معلقة',
                'expired': 'منتهية',
                'other': 'أخرى',
              }.entries)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: ChoiceChip(
                    label: Text(entry.value),
                    selected: filter == entry.key,
                    onSelected: (_) {
                      setState(() => filter = entry.key);
                      load();
                    },
                  ),
                ),
            ],
          ),
        ),
        if (loading) const LinearProgressIndicator(minHeight: 2),
        if (error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    rows.isEmpty
                        ? error
                        : 'تعذر التحديث؛ المعروض آخر بيانات محمّلة. $error',
                  ),
                ),
                TextButton(
                  onPressed: loading ? null : load,
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: load,
            child: rows.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      if (!loading && error.isEmpty)
                        const EmptyState(
                          'لا توجد عضويات مطابقة للبحث والتصفية',
                        ),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: rows.length + (hasMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == rows.length) {
                        return TextButton(
                          onPressed: loading ? null : () => load(more: true),
                          child: const Text('تحميل المزيد'),
                        );
                      }
                      final row = rows[index], profile = mapOf(row['profile']);
                      final duplicate =
                          duplicates[memberIntegrityKey(row)] ?? 1;
                      return Card(
                        key: ValueKey(row['id']),
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          onTap: () => details(row),
                          leading: CircleAvatar(
                            child: Text(
                              s(profile['full_name'], '؟').characters.first,
                            ),
                          ),
                          title: Text(
                            s(profile['full_name'], 'بدون اسم'),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s(row['member_number']),
                                textDirection: TextDirection.ltr,
                              ),
                              Text(
                                s(profile['phone']),
                                textDirection: TextDirection.ltr,
                              ),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  AdminStatusChip(effectiveMemberStatus(row)),
                                  Text(
                                    'الانتهاء: ${dateText(row['expires_at'])}',
                                  ),
                                ],
                              ),
                              if (row['membership_kind'] == 'family')
                                const Text('عضوية فرد عائلة'),
                              if (duplicate > 1)
                                const Text(
                                  'رقم عضوية مكرر؛ يحتاج مراجعة',
                                  style: TextStyle(color: AdminPalette.warning),
                                ),
                            ],
                          ),
                          trailing: const Icon(Icons.chevron_left),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class MemberDetailsScreen extends StatefulWidget {
  const MemberDetailsScreen({
    super.key,
    required this.repository,
    required this.membershipId,
    this.canWrite = false,
    this.canReview = false,
  });
  final AdminRepository repository;
  final String membershipId;
  final bool canWrite, canReview;
  @override
  State<MemberDetailsScreen> createState() => _MemberDetailsScreenState();
}

class _MemberDetailsScreenState extends State<MemberDetailsScreen> {
  Map<String, dynamic>? data;
  String error = '', section = 'details';
  bool loading = false, busy = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (!mounted) return;
    if (loading) return;
    setState(() => loading = true);
    try {
      final fresh = await widget.repository.memberDetails(widget.membershipId);
      if (mounted) {
        setState(() {
          data = fresh;
          error = '';
        });
      }
    } on AdminApiException catch (e) {
      if (mounted) error = adminErrorText(e);
    } catch (_) {
      if (mounted) error = 'تعذر تحميل ملف العضو.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> changeStatus() async {
    if (busy || loading || error.isNotEmpty || !widget.canWrite) return;
    final m = mapOf(data?['membership']);
    final suspended = m['status'] == 'suspended';
    final ok = await confirmAdmin(
      context,
      title: suspended ? 'فك إيقاف العضوية؟' : 'تعليق العضوية؟',
      body: suspended
          ? 'فك الإيقاف لا يضيف مدة. العضوية المنتهية تحتاج تجديدًا.'
          : 'سيتم إيقاف البطاقة ورموز المسح النشطة.',
    );
    if (!ok || !mounted) return;
    setState(() => busy = true);
    try {
      await widget.repository.membershipStatus(
        widget.membershipId,
        suspended ? 'active' : 'suspended',
      );
      await load();
    } on AdminApiException catch (e) {
      if (mounted) showAdminSnack(context, adminErrorText(e), error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = data,
        m = mapOf(current?['membership']),
        profile = mapOf(current?['profile']);
    final status = effectiveMemberStatus(m);
    final family = m['membership_kind'] == 'family';
    return Scaffold(
      appBar: AppBar(
        title: const Text('ملف العضو'),
        actions: [
          IconButton(
            tooltip: 'تحديث ملف العضو',
            onPressed: loading || busy ? null : load,
            icon: const Icon(Icons.sync),
          ),
        ],
      ),
      body: current == null
          ? Center(
              child: loading
                  ? const CircularProgressIndicator()
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(error),
                        TextButton(
                          onPressed: load,
                          child: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
            )
          : RefreshIndicator(
              onRefresh: load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  if (loading || busy) const LinearProgressIndicator(),
                  if (error.isNotEmpty)
                    Text(
                      'تعذر التحديث؛ المعروض آخر بيانات محمّلة. $error',
                      style: const TextStyle(color: AdminPalette.warning),
                    ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s(profile['full_name'], 'بدون اسم'),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            s(m['member_number']),
                            textDirection: TextDirection.ltr,
                          ),
                          Text(
                            s(profile['phone']),
                            textDirection: TextDirection.ltr,
                          ),
                          Wrap(
                            spacing: 8,
                            children: [
                              AdminStatusChip(status),
                              if (family) const Text('فرد عائلة'),
                            ],
                          ),
                          Text('الانتهاء: ${dateText(m['expires_at'])}'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final entry in const {
                        'details': 'البيانات',
                        'cards': 'البطاقة',
                        'family': 'العائلة',
                      }.entries)
                        ChoiceChip(
                          label: Text(entry.value),
                          selected: section == entry.key,
                          onSelected: (_) =>
                              setState(() => section = entry.key),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (section == 'details') ...[
                    _panel('العضوية', [
                      Text('الخطة: ${s(m['plan_code'])}'),
                      Text(
                        'التوفير: ${money(mapOf(current['balance'])['savings_syp'])}',
                      ),
                      Text(
                        'النقاط: ${number(mapOf(current['balance'])['points_balance'])}',
                      ),
                    ]),
                    if (widget.canReview && !family)
                      OutlinedButton.icon(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => RenewalReviewScreen(
                                repository: widget.repository,
                                membershipId: widget.membershipId,
                              ),
                            ),
                          );
                          if (mounted) await load();
                        },
                        icon: const Icon(Icons.autorenew),
                        label: const Text('طلبات تجديد هذا العضو'),
                      ),
                    if (widget.canWrite &&
                        {'active', 'expired', 'suspended'}.contains(status))
                      TextButton.icon(
                        onPressed: loading || busy || error.isNotEmpty
                            ? null
                            : changeStatus,
                        icon: const Icon(Icons.pause_circle_outline),
                        label: Text(
                          status == 'suspended'
                              ? 'فك إيقاف العضوية'
                              : 'تعليق العضوية',
                        ),
                      ),
                  ],
                  if (section == 'cards') _cards(current),
                  if (section == 'family') ...[
                    if (widget.canWrite && !family && status == 'active')
                      FilledButton.icon(
                        onPressed: loading || busy || error.isNotEmpty
                            ? null
                            : () async {
                                await showMembershipInvite(
                                  context,
                                  widget.repository,
                                  membershipId: widget.membershipId,
                                );
                                if (mounted) await load();
                              },
                        icon: const Icon(Icons.person_add_alt_1),
                        label: const Text('إضافة فرد للعائلة'),
                      ),
                    _family(current),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _panel(String title, List<Widget> children) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    ),
  );
  Widget _cards(Map<String, dynamic> value) {
    final cards = mapOf(value['cards']);
    final digital = mapList(cards['member_cards']),
        physical = mapList(cards['inventory']);
    return _panel('البطاقات المرتبطة', [
      if (digital.isEmpty && physical.isEmpty)
        const Text('لا توجد بطاقة مرتبطة'),
      for (final entry in [
        ...digital.map((r) => {...r, 'kind': 'رقمية'}),
        ...physical.map((r) => {...r, 'kind': 'مطبوعة'}),
      ])
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            s(entry['card_public_id']),
            textDirection: TextDirection.ltr,
          ),
          subtitle: Text(s(entry['kind'])),
          trailing: AdminStatusChip(s(entry['status'])),
        ),
    ]);
  }

  Widget _family(Map<String, dynamic> value) {
    final rows = mapList(value['family']);
    return _panel('أفراد العائلة', [
      if (rows.isEmpty) const Text('لا يوجد أفراد عائلة مرتبطون'),
      for (final row in rows)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            s(
              mapOf(row['profile'])['full_name'],
              s(row['invited_name'], 'فرد عائلة'),
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s(row['relation'])),
              Text(s(row['invite_phone']), textDirection: TextDirection.ltr),
              const SizedBox(height: 4),
              AdminStatusChip(
                s(row['status']),
                label: s(row['status']) == 'pending' ? 'بانتظار التفعيل' : null,
              ),
            ],
          ),
          onTap:
              s(row['family_membership_id']).isEmpty ||
                  row['family_membership_id'] == widget.membershipId
              ? null
              : () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MemberDetailsScreen(
                      repository: widget.repository,
                      membershipId: s(row['family_membership_id']),
                      canWrite: widget.canWrite,
                      canReview: widget.canReview,
                    ),
                  ),
                ),
        ),
    ]);
  }

}
