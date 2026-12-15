import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/localization/jovx_family_strings.dart';
import '../../../core/widgets/jovx_brand_panel.dart';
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
  const FamilyScreen({
    super.key,
    required this.isFamilyAccount,
    this.memberNumber = '',
    this.repository,
    this.openAdd = false,
  });

  /// The signed-in account is a family account, not the card holder.
  final bool isFamilyAccount;

  /// The holder's own member number, shown on the wallet (a family account gets the holder's from the server).
  final String memberNumber;

  /// Replaced in tests.
  final FamilyRepository? repository;

  /// The holder came here to add someone: the add form opens once the seats
  /// are known, if one is free.
  final bool openAdd;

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
    _controller.load().then((_) {
      if (mounted && widget.openAdd && _canAdd) _openAdd();
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _controller.dispose();
    super.dispose();
  }

  /// At most this many free seats are listed; the line above the list says how many there are.
  static const _shownFreeSeats = 4;

  /// The holder has a free seat and nothing else is being sent.
  bool get _canAdd {
    final o = _controller.overview;
    return !widget.isFamilyAccount && o != null && o.slots > 0 && !o.full && !_controller.busy;
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final bar = JovxBrandBar(
      title: JovxFamilyStrings.title,
      start: Navigator.canPop(context)
          ? JovxBrandCircleButton(
              tooltip: JovxFamilyStrings.back,
              onPressed: () => Navigator.maybePop(context),
              child: const BackButtonIcon(),
            )
          : null,
      end: JovxBrandCircleButton(
        tooltip: JovxFamilyStrings.refresh,
        onPressed: c.refreshing ? null : () => c.load(refresh: true),
        child: const Icon(Icons.refresh),
      ),
    );
    return Scaffold(
      body: c.loading
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                JovxBrandTopPanel(bar: bar, compact: true, child: const JovxSkeletonBar(height: 96, radius: 16)),
                const Padding(padding: EdgeInsets.all(16), child: JovxSkeletonBar(height: 94, radius: 20)),
              ],
            )
          : RefreshIndicator(
              onRefresh: () => c.load(refresh: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
                children: [
                  _head(bar),
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (c.loadError != null) _errorCard(c.loadError!),
                        if (widget.isFamilyAccount) ..._familyAccountBody() else ..._holderBody(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  /// The green head: the wallet once the page has its data, the bare bar otherwise.
  Widget _head(Widget bar) {
    final p = _controller.profile;
    if (widget.isFamilyAccount) {
      if (p == null) return JovxBrandTopPanel(bar: bar, compact: true, child: const SizedBox());
      return FamilyWalletPanel(
        bar: bar,
        isHolder: false,
        wallet: _controller.wallet,
        holderName: p.holderName,
        memberNumber: p.holderMemberNumber,
      );
    }
    if (_controller.overview == null) return JovxBrandTopPanel(bar: bar, compact: true, child: const SizedBox());
    return FamilyWalletPanel(
      bar: bar,
      isHolder: true,
      wallet: _controller.wallet,
      holderName: '',
      memberNumber: widget.memberNumber,
    );
  }

  List<Widget> _holderBody() {
    final o = _controller.overview;
    if (o == null) return const [];
    final muted = TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.45);
    // Why nobody can be added, in words: no free seat is listed then.
    final blocked = o.slots <= 0
        ? JovxFamilyStrings.noSeats
        : o.full
        ? JovxFamilyStrings.seatsFull
        : null;
    return [
      // Side by side; the seats go under the title when large text needs the room.
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        children: [
          const Text(JovxFamilyStrings.membersTitle, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          if (o.slots > 0)
            Text(
              JovxFamilyStrings.seatsLeft(o.used, o.slots),
              key: const Key('family-seats'),
              style: muted.copyWith(fontWeight: FontWeight.w600),
            ),
        ],
      ),
      const SizedBox(height: 4),
      Text(
        o.accounts.isEmpty && blocked == null ? JovxFamilyStrings.emptyBody : JovxFamilyStrings.membersNote,
        style: muted,
      ),
      const SizedBox(height: 12),
      for (final a in o.accounts)
        FamilyAccountCard(account: a, onResetPin: () => _resetPin(a), onRemove: () => _confirmRemove(a)),
      // The free seats stand where the next members will: each opens the form.
      for (var i = 0; i < math.min(o.slots - o.used, _shownFreeSeats); i++)
        FamilyFreeSeatCard(
          key: Key(i == 0 ? 'family-add' : 'family-add-$i'),
          onTap: _canAdd ? _openAdd : null,
        ),
      if (blocked != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(blocked, key: const Key('family-add-blocked'), textAlign: TextAlign.center, style: muted),
        ),
    ];
  }

  List<Widget> _familyAccountBody() {
    final p = _controller.profile;
    if (p == null) return const [];
    return [FamilyMemberInfo(profile: p)];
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

  Future<void> _openAdd() => showFamilyAddSheet(
    context,
    onSubmit: (name, phone, pin) => _controller.add(name: name, phone: phone, pin: pin),
  );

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
