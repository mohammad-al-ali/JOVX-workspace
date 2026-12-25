import 'package:flutter/material.dart';

import '../../core/network/admin_api.dart';
import '../../core/theme/admin_tokens.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';
import '../../widgets/admin_load_problem.dart';
import 'card_scanner_screen.dart';

class CardsScreen extends StatefulWidget {
  final AdminRepository repository;
  final bool canWrite;
  const CardsScreen({
    super.key,
    required this.repository,
    this.canWrite = true,
  });
  @override
  State<CardsScreen> createState() => CardsScreenState();
}

class CardsScreenState extends State<CardsScreen> {
  final search = TextEditingController();
  String filter = '';
  List<Map<String, dynamic>> rows = const [];
  bool loading = true;
  String busyId = '', error = '';
  int revision = 0;
  bool registering = false;
  bool savingCard = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> load() async {
    if (!mounted) return;
    final request = ++revision;
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final data = await widget.repository.cards(
        status: filter,
        query: search.text,
      );
      if (!mounted || request != revision) return;
      rows = mapList(data['rows']);
    } on AdminApiException catch (e) {
      if (mounted && request == revision) error = adminErrorText(e);
    } catch (_) {
      if (mounted && request == revision) error = 'تعذر تحميل البطاقات.';
    } finally {
      if (mounted && request == revision) setState(() => loading = false);
    }
  }

  Future<void> scan() async {
    if (registering || !widget.canWrite) return;
    setState(() => registering = true);
    try {
      final value = await Navigator.push<String>(
        context,
        MaterialPageRoute(builder: (_) => const CardScannerScreen()),
      );
      if (mounted && value != null && value.trim().isNotEmpty) {
        await register(value);
      }
    } finally {
      if (mounted) setState(() => registering = false);
    }
  }

  Future<void> manual() async {
    if (registering || !widget.canWrite) return;
    setState(() => registering = true);
    try {
      final value = await showDialog<String>(
        context: context,
        builder: (_) => const _CardEntryDialog(),
      );
      if (mounted && value != null && value.trim().isNotEmpty) {
        await register(value);
      }
    } finally {
      if (mounted) setState(() => registering = false);
    }
  }

  Future<void> register(String raw) async {
    if (!widget.canWrite || savingCard) return;
    setState(() => savingCard = true);
    try {
      final result = await widget.repository.registerCard(raw);
      if (!mounted) return;
      showAdminSnack(
        context,
        b(result['already_exists'])
            ? 'البطاقة مسجّلة مسبقًا.'
            : b(result['linked_existing'])
            ? 'البطاقة مرتبطة بعضو سابق، وأُضيفت إلى سجل البطاقات.'
            : 'تم تسجيل البطاقة. يستطيع الزبون الآن مسحها من تطبيقه وإكمال التفعيل.',
      );
      await load();
    } on AdminApiException catch (e) {
      if (mounted) showAdminSnack(context, adminErrorText(e), error: true);
    } catch (_) {
      if (mounted) {
        showAdminSnack(
          context,
          'تعذر تأكيد التسجيل. أعد المحاولة؛ البطاقة نفسها لا تُضاف مرتين.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => savingCard = false);
    }
  }

  Future<void> status(Map<String, dynamic> row, String next) async {
    final id = s(row['id']);
    setState(() => busyId = id);
    try {
      await widget.repository.setCardStatus(id, next);
      await load();
    } on AdminApiException catch (e) {
      if (mounted) showAdminSnack(context, adminErrorText(e), error: true);
    } finally {
      if (mounted) setState(() => busyId = '');
    }
  }

  Future<void> delete(Map<String, dynamic> row) async {
    final member = mapOf(row['member']);
    final claimed = member.isNotEmpty || s(row['status']) == 'claimed';
    final ok = await confirmAdmin(
      context,
      title: 'حذف البطاقة؟',
      body: claimed
          ? 'سيتم حذف البطاقة وربطها فقط، مع الحفاظ على حساب العضو.'
          : 'سيتم حذف البطاقة غير المفعلة من المخزون.',
      confirm: 'حذف',
      destructive: true,
    );
    if (!ok) return;
    try {
      await widget.repository.deleteCard(s(row['id']), claimed: claimed);
      await load();
    } on AdminApiException catch (e) {
      if (mounted) showAdminSnack(context, adminErrorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: search,
                      onSubmitted: (_) => load(),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'ابحث بالبطاقة أو العضو',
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
                ],
              ),
              const SizedBox(height: AdminSpace.xs),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final entry in const {
                      '': 'الكل',
                      'ready': 'جاهزة',
                      'claimed': 'مفعلة',
                      'blocked': 'محظورة',
                    }.entries)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: ChoiceChip(
                          label: Text(entry.value),
                          selected: filter == entry.key,
                          onSelected: (_) {
                            setState(() {
                              filter = entry.key;
                              rows = [];
                            });
                            load();
                          },
                        ),
                      ),
                  ],
                ),
              ),
              if (widget.canWrite) ...[
                const SizedBox(height: 9),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: registering ? null : scan,
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('إضافة بطاقة زبون بالمسح'),
                    ),
                    OutlinedButton.icon(
                      onPressed: registering ? null : manual,
                      icon: const Icon(Icons.keyboard_alt_outlined),
                      label: const Text('إدخال الباركود يدويًا'),
                    ),
                  ],
                ),
                if (savingCard) const LinearProgressIndicator(),
                const SizedBox(height: AdminSpace.xs),
                Text(
                  'تسجيل البطاقات الجديدة حصراً من الإدارة. بعد التسجيل يكمل الزبون التفعيل من تطبيقه.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
        if (error.isNotEmpty && rows.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: Text(error)),
                TextButton(
                  onPressed: loading ? null : load,
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: load,
                  child: rows.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            if (error.isNotEmpty)
                              AdminLoadProblem(message: error, onRetry: load)
                            else
                              const EmptyState(
                                'لا توجد بطاقات ضمن هذه التصفية',
                              ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                          itemCount: rows.length,
                          itemBuilder: (context, index) {
                            final row = rows[index];
                            final member = mapOf(row['member']);
                            final id = s(row['id']);
                            final st = s(row['status']);
                            return Card(
                              margin: const EdgeInsets.only(bottom: 9),
                              child: ListTile(
                                leading: const CircleAvatar(
                                  child: Icon(Icons.credit_card_outlined),
                                ),
                                title: _CardInventoryRef(
                                  value: s(row['inventory_ref']),
                                ),
                                subtitle: member.isEmpty
                                    ? const Text('بطاقة غير مرتبطة بعضو')
                                    : Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(s(member['full_name'], 'عضو')),
                                          Text(
                                            s(member['member_number']),
                                            textDirection: TextDirection.ltr,
                                          ),
                                          Text(
                                            s(member['phone']),
                                            textDirection: TextDirection.ltr,
                                          ),
                                        ],
                                      ),
                                isThreeLine: member.isNotEmpty,
                                trailing: busyId == id
                                    ? const SizedBox.square(
                                        dimension: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : widget.canWrite
                                    ? PopupMenuButton<String>(
                                        onSelected: (value) {
                                          if (value == 'block') {
                                            status(row, 'blocked');
                                          }
                                          if (value == 'enable') {
                                            status(row, 'active');
                                          }
                                          if (value == 'delete') delete(row);
                                        },
                                        itemBuilder: (_) => [
                                          PopupMenuItem(
                                            enabled: false,
                                            child: AdminStatusChip(st),
                                          ),
                                          if (st != 'blocked')
                                            const PopupMenuItem(
                                              value: 'block',
                                              child: Text('تعطيل البطاقة'),
                                            ),
                                          if (st == 'blocked')
                                            const PopupMenuItem(
                                              value: 'enable',
                                              child: Text('إعادة التفعيل'),
                                            ),
                                          const PopupMenuItem(
                                            value: 'delete',
                                            child: Text('حذف البطاقة'),
                                          ),
                                        ],
                                      )
                                    : AdminStatusChip(st),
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

class _CardInventoryRef extends StatelessWidget {
  final String value;

  const _CardInventoryRef({required this.value});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        width: constraints.maxWidth,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            maxLines: 1,
            softWrap: false,
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
      ),
    );
  }
}

class _CardEntryDialog extends StatefulWidget {
  const _CardEntryDialog();
  @override
  State<_CardEntryDialog> createState() => _CardEntryDialogState();
}

class _CardEntryDialogState extends State<_CardEntryDialog> {
  final input = TextEditingController();
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void submit() {
    if (input.text.trim().isNotEmpty) Navigator.pop(context, input.text.trim());
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('تسجيل بطاقة زبون جديدة'),
    content: TextField(
      controller: input,
      textDirection: TextDirection.ltr,
      autofocus: true,
      autocorrect: false,
      enableSuggestions: false,
      onChanged: (_) => setState(() {}),
      onSubmitted: (_) => submit(),
      decoration: const InputDecoration(labelText: 'قيمة الباركود المطبوعة'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('رجوع'),
      ),
      FilledButton(
        onPressed: input.text.trim().isEmpty ? null : submit,
        child: const Text('تسجيل البطاقة'),
      ),
    ],
  );
}
