import 'package:flutter/material.dart';
import '../../data/admin_repository.dart';
import '../../core/utils/admin_utils.dart';
import '../../core/theme/admin_tokens.dart';
import '../../widgets/admin_load_problem.dart';
import 'partner_wallet_screen.dart';

class FrozenPointsScreen extends StatefulWidget {
  final AdminRepository repository;
  const FrozenPointsScreen({super.key, required this.repository});
  @override
  State<FrozenPointsScreen> createState() => _FrozenPointsScreenState();
}

class _FrozenPointsScreenState extends State<FrozenPointsScreen> {
  Map<String, dynamic>? data;
  bool busy = false;
  String error = '';
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final next = await widget.repository.api.function(
        'admin-store',
        query: const {'sales': '1', 'frozen': '1'},
      );
      if (mounted) setState(() => data = next);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = adminLoadFailure(
            e,
            'تعذر تحميل الأرصدة. هذه الصفحة متاحة للإدارة والمالية.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('أرصدة الحسابات المتوقفة'),
      actions: [
        IconButton(
          onPressed: busy ? null : load,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: data == null
        ? (error.isEmpty || busy
              ? const Center(child: CircularProgressIndicator())
              : AdminLoadProblem(message: error, onRetry: load))
        : ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (busy) const LinearProgressIndicator(),
        if (error.isNotEmpty) Text(error, style: const TextStyle(color: AdminPalette.danger)),
        const Text(
          'التوقف يجمّد استخدام الرصيد ولا يحذفه. يعود الاستخدام بعد إعادة تفعيل الحساب والعضوية. نقاط الزبائن لا تُسترجع للشركاء.',
        ),
        const SizedBox(height: 16),
        const Text(
          'محافظ الشركاء',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        if (data != null && mapList(data!['partners']).isEmpty)
          const Text('لا توجد أرصدة شركاء متوقفة.'),
        for (final p in mapList(data?['partners']))
          Card(
            child: ListTile(
              title: Text('${p['name']}'),
              subtitle: Text('${p['balance_points']} نقطة محفوظة'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PartnerWalletScreen(
                      repository: widget.repository,
                      partnerId: p['id'].toString(),
                    ),
                  ),
                );
                if (mounted) await load();
              },
            ),
          ),
        const SizedBox(height: 16),
        const Text(
          'أرصدة الزبائن',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const Text(
          'راجِع سبب الإيقاف أو انتهاء العضوية من إدارة العضوية. يُحفظ الرصيد دون نقل أو إلغاء؛ الحسابات العائلية تتبع محفظتها المشتركة.',
        ),
        if (data != null && mapList(data!['members']).isEmpty)
          const Text('لا توجد أرصدة زبائن متوقفة.'),
        for (final m in mapList(data?['members']))
          Card(
            child: ListTile(
              title: Text('${m['full_name']} • ${m['member_number']}'),
              subtitle: Text(
                '${m['balance_points']} نقطة محفوظة • ${m['status']}',
              ),
            ),
          ),
      ],
    ),
  );
}
