import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../widgets/admin_load_problem.dart';
import '../../../widgets/admin_widgets.dart';
import '../../admin_messages/admin_messages_providers.dart';
import '../../admin_messages/domain/admin_messages.dart';
import '../../admin_messages/presentation/admin_messages_strings.dart';
import '../../partner_contact_phone/presentation/partner_contact_phone_screen.dart';
import '../../partner_registration/presentation/temporary_pin.dart';
import '../../partner_tiers/domain/partner_tiers.dart';
import '../../partner_tiers/presentation/partner_tier_editor_screen.dart';
import '../../partner_tiers/presentation/partner_tier_style.dart';
import '../../partner_tiers/presentation/partner_tiers_screen.dart';
import '../../partners_list/domain/partners_list.dart';
import '../../partner_store/presentation/partner_store_screen.dart';
import '../domain/partner_file.dart';
import '../partner_file_providers.dart';
import 'partner_file_body.dart';
import 'partner_file_controller.dart';
import 'partner_file_dialogs.dart';
import 'partner_file_strings.dart';

/// Opens another page about this partner (its wallet, for one).
typedef PartnerPageBuilder = Widget Function(String partnerId, String partnerName);

/// Everything administration sees and may change about one partner, on the
/// Spring server. Pops `true` when something changed, so the list reloads.
class PartnerFileScreen extends ConsumerStatefulWidget {
  const PartnerFileScreen({
    super.key,
    required this.partnerId,
    this.partnerName = '',
    this.today,
    this.walletPage,
  });

  final String partnerId;

  /// Shown in the bar until the file is read.
  final String partnerName;

  /// Today, for "the tier ends in N days"; the clock when null.
  final DateTime? today;

  /// The partner's wallet page; no wallet line when null.
  final PartnerPageBuilder? walletPage;

  @override
  ConsumerState<PartnerFileScreen> createState() => _PartnerFileScreenState();
}

class _PartnerFileScreenState extends ConsumerState<PartnerFileScreen> {
  late final controller = PartnerFileController(
    ref.read(partnerFileRepositoryProvider),
    widget.partnerId,
  );

  DateTime get today => widget.today ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    controller.load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  /// Says how an action ended. Returns whether it succeeded.
  bool _report(PartnerFileFailure? failure, String success) {
    if (!mounted) return false;
    showAdminSnack(
      context,
      failure == null ? success : PartnerFileStrings.actionFailure(failure),
      error: failure != null,
    );
    return failure == null;
  }

  Future<T?> _open<T>(Widget page) =>
      Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

  Future<void> _activate() async =>
      _report(await controller.activate(), PartnerFileStrings.activated);

  Future<void> _suspend(PartnerFile file) async {
    final reason = await askPartnerReason(
      context,
      title: PartnerFileStrings.suspendTitle(file.name),
      body: PartnerFileStrings.suspendBody,
      confirm: PartnerFileStrings.suspend,
    );
    if (reason == null) return;
    _report(await controller.suspend(reason), PartnerFileStrings.suspended);
  }

  Future<void> _reactivate(PartnerFile file) async {
    final ok = await confirmAdmin(
      context,
      title: PartnerFileStrings.reactivateTitle(file.name),
      body: PartnerFileStrings.reactivateBody,
      confirm: PartnerFileStrings.reactivate,
    );
    if (!ok) return;
    _report(await controller.reactivate(), PartnerFileStrings.reactivated);
  }

  Future<void> _terminate(PartnerFile file) async {
    final reason = await askPartnerReason(
      context,
      title: PartnerFileStrings.terminateTitle(file.name),
      body: PartnerFileStrings.terminateBody,
      confirm: PartnerFileStrings.terminate,
    );
    if (reason == null) return;
    _report(await controller.terminate(reason), PartnerFileStrings.terminated);
  }

  Future<void> _editDiscount(PartnerFile file) async {
    final value = await askPartnerDiscount(context, current: file.discountPercent);
    if (value == null) return;
    _report(await controller.setDiscount(value), PartnerFileStrings.discountSaved);
  }

  Future<void> _resetPin(PartnerFile file) async {
    final ok = await confirmAdmin(
      context,
      title: PartnerFileStrings.resetPinTitle,
      body: PartnerFileStrings.resetPinBody,
      confirm: PartnerFileStrings.resetPinConfirm,
    );
    if (!ok) return;
    // Made here, sent once, shown once: nothing keeps it afterwards.
    final pin = newTemporaryPin();
    final failure = await controller.resetPin(pin);
    if (!mounted) return;
    if (failure != null) {
      showAdminSnack(context, PartnerFileStrings.actionFailure(failure), error: true);
      return;
    }
    await showNewPartnerPin(context, phone: file.phone, pin: pin);
  }

  Future<void> _editContactPhone(PartnerFile file) async {
    await _open<void>(
      PartnerContactPhoneScreen(
        partnerId: file.id,
        partnerName: file.name,
        onSaved: (_) => controller.refreshAfterEdit(),
      ),
    );
  }

  Future<void> _editTier(PartnerFile file) async {
    final saved = await _open<bool>(
      PartnerTierEditorScreen(
        partner: TierPartner(
          id: file.id,
          name: file.name,
          tier: PartnerTierLevel.parse(file.tier),
          storeCount: file.stores.length,
          expiresOn: file.tierExpiresOn,
          terminated: file.status == PartnerStatus.terminated,
        ),
        repository: ref.read(partnerTierRepositoryProvider),
        today: today,
      ),
    );
    if (saved != true) return;
    await controller.refreshAfterEdit();
    if (mounted) showAdminSnack(context, PartnerFileStrings.tierSaved);
  }

  Future<void> _manageStore(PartnerFile file, PartnerStore store) async {
    final changed = await _open<bool>(
      PartnerStoreScreen(
        partnerId: file.id,
        partnerName: file.name,
        storeId: store.id,
        storeName: store.name,
      ),
    );
    if (changed == true) await controller.refreshAfterEdit();
  }

  Future<void> _sendMessage(PartnerFile file) async {
    final message = await askPartnerMessage(context, partnerName: file.name);
    if (message == null) return;
    try {
      final reached = await ref
          .read(adminMessagesRepositoryProvider)
          .send(
            audience: MessageAudience.partners,
            partnerId: file.id,
            title: message.title,
            body: message.body,
          );
      if (!mounted) return;
      showAdminSnack(
        context,
        reached > 0 ? PartnerFileStrings.messageSent : PartnerFileStrings.messageNotRaised,
        error: reached == 0,
      );
    } on AdminMessagesException catch (error) {
      if (mounted) {
        showAdminSnack(context, const AdminMessagesStrings().failure(error.reason), error: true);
      }
    }
  }

  Future<void> _stopEmployee(PartnerEmployee employee) async {
    final reason = await askPartnerReason(
      context,
      title: PartnerFileStrings.stopEmployeeTitle(employee.name),
      body: PartnerFileStrings.stopEmployeeBody,
      confirm: PartnerFileStrings.stopEmployee,
    );
    if (reason == null) return;
    _report(
      await controller.setEmployeeSuspended(employee, suspended: true, reason: reason),
      PartnerFileStrings.employeeStoppedDone,
    );
  }

  Future<void> _liftEmployee(PartnerEmployee employee) async => _report(
    await controller.setEmployeeSuspended(employee, suspended: false),
    PartnerFileStrings.employeeLifted,
  );

  String _tierText(PartnerFile file) {
    final tier = PartnerTierLevel.parse(file.tier);
    final ends = file.tierExpiresOn;
    return !tier.featured || ends == null ? tier.label : '${tier.label} · ${tierEndsText(ends, today)}';
  }

  PartnerFileActions _actions(PartnerFile file) => PartnerFileActions(
    activate: _activate,
    reactivate: () => _reactivate(file),
    editContactPhone: () => _editContactPhone(file),
    editDiscount: () => _editDiscount(file),
    editTier: () => _editTier(file),
    manageStore: (store) => _manageStore(file, store),
    sendMessage: () => _sendMessage(file),
    resetPin: () => _resetPin(file),
    suspend: () => _suspend(file),
    terminate: () => _terminate(file),
    stopEmployee: _stopEmployee,
    liftEmployee: _liftEmployee,
    openWallet: widget.walletPage == null
        ? null
        : () => _open<void>(widget.walletPage!(file.id, file.name)),
  );

  Widget _body() {
    final file = controller.file;
    if (file == null) {
      final failure = controller.loadFailure;
      if (failure == null) return const Center(child: CircularProgressIndicator());
      return AdminLoadProblem(
        message: PartnerFileStrings.loadFailure(failure),
        onRetry: controller.loading ? null : controller.load,
      );
    }
    return RefreshIndicator(
      onRefresh: controller.load,
      child: PartnerFileBody(
        file: file,
        controller: controller,
        tierText: _tierText(file),
        actions: _actions(file),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, controller.changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            controller.file?.name ??
                (widget.partnerName.isEmpty ? PartnerFileStrings.title : widget.partnerName),
          ),
        ),
        body: _body(),
      ),
    ),
  );
}
