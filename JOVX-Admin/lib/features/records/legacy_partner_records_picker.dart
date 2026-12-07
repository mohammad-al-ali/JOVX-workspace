import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/admin_api.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';
import 'source_records_screen.dart';

/// Picks a partner whose recorded activity to review. The records still sit in
/// Supabase under the legacy partner ids, so this picker reads the legacy list
/// (not the Spring one) until the records themselves migrate.
class LegacyPartnerRecordsPicker extends StatefulWidget {
  final AdminRepository repository;
  const LegacyPartnerRecordsPicker({super.key, required this.repository});

  @override
  State<LegacyPartnerRecordsPicker> createState() => _LegacyPartnerRecordsPickerState();
}

class _LegacyPartnerRecordsPickerState extends State<LegacyPartnerRecordsPicker> {
  final search = TextEditingController();
  Timer? _timer;
  List<Map<String, dynamic>> rows = const [];
  bool loading = true;
  String error = '';
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final revision = ++_revision;
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final result = await widget.repository.partners(q: search.text);
      if (!mounted || revision != _revision) return;
      rows = mapList(result['rows']);
    } catch (e) {
      if (!mounted || revision != _revision) return;
      rows = const [];
      error = e is AdminApiException ? adminErrorText(e) : 'تعذر تحميل الشركاء. حاول مجددًا.';
    } finally {
      if (mounted && revision == _revision) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: [
          TextField(
            controller: search,
            onChanged: (_) {
              _timer?.cancel();
              _timer = Timer(const Duration(milliseconds: 350), load);
            },
            decoration: const InputDecoration(
              labelText: 'ابحث عن شريك',
              hintText: 'الاسم أو الهاتف',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          if (loading) const LinearProgressIndicator(),
          if (error.isNotEmpty)
            Column(children: [
              Text(error),
              TextButton(onPressed: loading ? null : load, child: const Text('إعادة المحاولة')),
            ]),
          if (!loading && error.isEmpty && rows.isEmpty) const EmptyState('لا توجد نتائج مطابقة'),
          for (final partner in rows)
            Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.storefront_outlined)),
                title: Text(s(partner['name']), style: const TextStyle(fontWeight: FontWeight.w900)),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SourceRecordsScreen.partner(
                      widget.repository,
                      s(partner['id']),
                      s(partner['name']),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
