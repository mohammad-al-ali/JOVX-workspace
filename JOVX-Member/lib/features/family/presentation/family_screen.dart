import 'package:flutter/material.dart';
import '../../../core/widgets/jovx_member_bar.dart';

import '../../../core/localization/jovx_family_strings.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../data/api_family_repository.dart';
import '../domain/family_repository.dart';
import 'family_controller.dart';
import 'family_dialogs.dart';
import 'family_widgets.dart';

/// "العائلة": the card holder manages the family accounts and sees the household
/// savings; a family account reads its own page. Everything comes from the Spring API.
class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key, required this.isFamilyAccount, this.memberNumber = '', this.repository});

  /// The signed-in account is a family account, not the card holder.
  final bool isFamilyAccount;

  /// The holder's own member number, shown on the wallet (a family account gets the holder's from the server).
  final String memberNumber;

  /// Replaced in tests.
  final FamilyRepository? repository;

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  late final FamilyController _controller = FamilyController(
    repository: widget.repository ?? ApiFamilyRepository(),
    isFamilyAccount: widget.isFamilyAccount,
  )..addListener(_changed);

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Scaffold(
      appBar: JovxMemberBar(
        title: JovxFamilyStrings.title,
        actions: [
          IconButton(
            tooltip: JovxFamilyStrings.refresh,
            onPressed: c.refreshing ? null : () => c.load(refresh: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: c.loading
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  JovxSkeletonBar(height: 178, radius: 24),
                  SizedBox(height: 16),
                  JovxSkeletonBar(height: 94, radius: 20),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () => c.load(refresh: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  if (c.loadError != null) _errorCard(c.loadError!),
                  if (widget.isFamilyAccount) ..._familyAccountBody() else ..._holderBody(),
                ],
              ),
            ),
    );
  }

  List<Widget> _holderBody() {
    final o = _controller.overview;
    if (o == null) return const [];
    return [
      FamilyWalletPanel(
        isHolder: true,
        wallet: _controller.wallet,
        holderName: '',
        memberNumber: widget.memberNumber,
        used: o.used,
        slots: o.slots,
      ),
      const SizedBox(height: 18),
      const Text(JovxFamilyStrings.membersTitle, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      Text(
        JovxFamilyStrings.membersNote,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.45),
      ),
      const SizedBox(height: 12),
      if (o.accounts.isEmpty)
        _empty()
      else
        for (final a in o.accounts)
          FamilyAccountCard(account: a, onResetPin: () => _resetPin(a), onRemove: () => _confirmRemove(a)),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: o.slots <= 0 || o.full || _controller.busy ? null : _openAdd,
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(o.full ? JovxFamilyStrings.seatsFull : JovxFamilyStrings.add),
      ),
    ];
  }

  List<Widget> _familyAccountBody() {
    final p = _controller.profile;
    if (p == null) return const [];
    return [
      FamilyWalletPanel(
        isHolder: false,
        wallet: _controller.wallet,
        holderName: p.holderName,
        memberNumber: p.holderMemberNumber,
      ),
      const SizedBox(height: 18),
      FamilyMemberInfo(profile: p),
    ];
  }

  Widget _empty() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            const Icon(Icons.group_add_outlined, size: 38),
            const SizedBox(height: 9),
            const Text(JovxFamilyStrings.emptyTitle, style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              JovxFamilyStrings.emptyBody,
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorCard(String code) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            const Icon(Icons.error_outline),
            const SizedBox(height: 6),
            Text(
              code == 'REQUEST_FAILED' ? JovxFamilyStrings.loadFailed : JovxFamilyStrings.error(code),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _controller.load,
              icon: const Icon(Icons.refresh),
              label: const Text(JovxFamilyStrings.retry),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAdd() async {
    await showDialog<bool>(
      context: context,
      builder: (_) => FamilyAddDialog(onSubmit: (name, phone, pin) => _controller.add(name: name, phone: phone, pin: pin)),
    );
  }

  Future<void> _resetPin(FamilyAccount account) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => FamilyPinDialog(onSubmit: (pin) => _controller.resetPin(account.id, pin)),
    );
    if (saved == true && mounted) showJovxSnack(context, JovxFamilyStrings.pinChanged);
  }

  Future<void> _confirmRemove(FamilyAccount account) async {
    final name = account.name.isEmpty ? JovxFamilyStrings.memberDefaultName : account.name;
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(JovxFamilyStrings.removeTitle(name)),
        content: const Text(JovxFamilyStrings.removeBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text(JovxFamilyStrings.cancel)),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.delete_outline),
            label: const Text(JovxFamilyStrings.removeAction),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
          ),
        ],
      ),
    );
    if (approved != true) return;
    final code = await _controller.remove(account.id);
    if (!mounted) return;
    showJovxSnack(context, code == null ? JovxFamilyStrings.removed : JovxFamilyStrings.error(code));
  }
}
