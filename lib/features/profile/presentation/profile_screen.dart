import '../../daily_rewards/presentation/daily_prizes_screen.dart';
import '../../../core/widgets/jovx_brand_panel.dart';
import 'dart:async';
import '../../../core/router/customer_home_navigation.dart';
import '../../../core/router/logout_confirmation.dart';

import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/brand/jovx_mark.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_image_headers.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../../core/widgets/jovx_v3_chrome.dart';
import '../../../core/utils/jovx_member_presentation.dart';
import '../../../core/platform/native_image_picker.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../account/presentation/account_details_screen.dart';
import '../../account/presentation/account_security_screen.dart';
import '../../account/presentation/privacy_hub_screen.dart';
import '../../family/presentation/family_screen.dart';
import '../../diagnostics/presentation/app_diagnostics_screen.dart';
import '../../points/presentation/points_screen.dart';
import '../../savings/presentation/savings_screen.dart';
import '../../support/presentation/support_screen.dart';
import '../../store/presentation/my_orders_entry_screen.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/design/jovx_spacing.dart';

const bool _profileDiagnosticsEnabled = bool.fromEnvironment(
  'JOVX_DIAGNOSTICS',
  defaultValue: false,
);

class ProfileScreen extends StatefulWidget {
  final JovxController controller;
  final bool listenToController;

  const ProfileScreen({
    super.key,
    required this.controller,
    this.listenToController = true,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final picker = const NativeImagePicker();
  bool avatarBusy = false;
  String avatarError = '';
  bool _initialMemberLoadPending = false;

  JovxController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _initialMemberLoadPending = controller.loggedIn && controller.member == null;
    if (controller.loggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_loadAccount());
      });
    }
  }

  Future<void> _loadAccount() async {
    try {
      if (!controller.loggedIn) return;
      if (controller.member == null) {
        await controller.refreshMember();
      }
      if (!mounted || !controller.loggedIn || controller.member == null) return;
      unawaited(controller.refreshSavings());
    } finally {
      if (mounted && _initialMemberLoadPending) {
        setState(() => _initialMemberLoadPending = false);
      }
    }
  }

  Future<void> _retryMemberLoad() async {
    await controller.refreshMember();
    if (!mounted || !controller.loggedIn || controller.member == null) return;
    unawaited(controller.refreshSavings());
  }

  Future<void> uploadAvatar({bool camera = false}) async {
    if (avatarBusy) return;
    String? image;
    try {
      image = camera
          ? await picker.captureJpegDataUri(
              square: true,
              maxBytes: 900000,
              maxDimension: 1024,
            )
          : await picker.pickJpegDataUri(
              square: true,
              maxBytes: 900000,
              maxDimension: 1024,
            );
    } on NativeImagePickerException {
      if (mounted) {
        setState(() => avatarError = camera
            ? 'تعذر فتح الكاميرا أو تجهيز الصورة.'
            : 'تعذر فتح معرض الصور أو تجهيز الصورة.');
      }
      return;
    }
    if (image == null || image.isEmpty) return;

    avatarBusy = true;
    avatarError = '';
    setState(() {});
    try {
      await controller.memberRepo.uploadAvatar(image);
      await controller.refreshMember();
    } on JovxApiException catch (e) {
      avatarError = _avatarError(e.code);
    } catch (_) {
      avatarError = 'تعذر رفع الصورة.';
    } finally {
      avatarBusy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _showAvatarActions() async {
    if (avatarBusy) return;
    final hasAvatar = controller.member?.avatarUrl.isNotEmpty == true;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('التقاط صورة'),
                onTap: () => Navigator.pop(context, 'camera'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('اختيار من المعرض'),
                onTap: () => Navigator.pop(context, 'gallery'),
              ),
              if (hasAvatar)
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('حذف الصورة'),
                  onTap: () => Navigator.pop(context, 'delete'),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'camera') {
      await uploadAvatar(camera: true);
    } else if (action == 'gallery') {
      await uploadAvatar();
    } else if (action == 'delete') {
      await deleteAvatar();
    }
  }

  Future<void> deleteAvatar() async {
    if (avatarBusy || controller.member?.avatarUrl.isEmpty != false) return;
    final approved = await showJovxConfirm(context, title: 'حذف صورة الحساب؟', body: 'ستعود صورة الحساب إلى الأيقونة الافتراضية.', confirmText: 'حذف الصورة', cancelText: 'رجوع');
    if (approved != true) return;

    avatarBusy = true;
    avatarError = '';
    setState(() {});
    try {
      await controller.memberRepo.deleteAvatar();
      await controller.refreshMember();
    } on JovxApiException catch (e) {
      avatarError = _avatarError(e.code);
    } catch (_) {
      avatarError = 'تعذر حذف الصورة.';
    } finally {
      avatarBusy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _guestSupportInfo(
    BuildContext context,
  ) async {
    final login = await showJovxConfirm(context, title: 'خدمة العملاء', body: 'حتى نحافظ على المحادثة ونربط الردود بصاحبها، خدمة العملاء داخل التطبيق متاحة بعد تسجيل الدخول أو تفعيل بطاقة JOVX.', confirmText: 'تسجيل الدخول', cancelText: 'متابعة كزائر');

    if (login == true) {
      CustomerHomeNavigation.goLogin(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = widget.listenToController
        ? AnimatedBuilder(
            animation: controller,
            builder: (context, _) => _buildContent(context),
          )
        : _buildContent(context);

    // Profile is now opened as a standalone route instead of living inside
    // AppShell's Scaffold. Give the route its own Material surface so the
    // spaces around cards never fall back to the platform/route background.
    return Scaffold(
      backgroundColor: JovxColors.softWhite,
      body: SafeArea(child: content),
    );
  }

  Widget _buildMemberLoadFailure(BuildContext context) {
    final message = controller.memberLoadError;
    final code = controller.memberLoadErrorCode;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 40),
      children: [
        const Center(child: JovxWordmark(symbolSize: 23)),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(JovxSpacing.ml),
            child: Column(
              children: [
                const Icon(Icons.cloud_off_outlined, size: 42),
                const SizedBox(height: 14),
                Text(
                  'تعذر تحميل الحساب',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  message.isEmpty
                      ? 'لم تكتمل بيانات حسابك بعد. حاول تحميلها مجددًا.'
                      : message,
                  textAlign: TextAlign.center,
                ),
                if (code.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SelectableText(
                    'رمز التشخيص: $code',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: controller.memberRefreshing
                        ? null
                        : _retryMemberLoad,
                    icon: const Icon(Icons.refresh),
                    label: const Text('إعادة المحاولة'),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: const Text('العودة إلى الرئيسية'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(BuildContext context) {
    final m = controller.member;
    if (m == null && controller.loggedIn) {
      if (!controller.memberRefreshing && !_initialMemberLoadPending) {
        return _buildMemberLoadFailure(context);
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 110),
        children: const [
          Center(child: JovxWordmark(symbolSize: 23)),
          SizedBox(height: 14),
          JovxSkeletonBar(height: 142, radius: 24),
          SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: JovxSkeletonBar(height: 72, radius: 18)),
              SizedBox(width: 10),
              Expanded(child: JovxSkeletonBar(height: 72, radius: 18)),
              SizedBox(width: 10),
              Expanded(child: JovxSkeletonBar(height: 72, radius: 18)),
            ],
          ),
          SizedBox(height: 18),
          JovxSkeletonBar(height: 112, radius: 20),
          SizedBox(height: 12),
          JovxSkeletonBar(height: 92, radius: 20),
        ],
      );
    }
    if (m == null) {
      return ListView(
        padding:
            const EdgeInsets.fromLTRB(
          16,
          28,
          16,
          110,
        ),
        children: [
          const Center(child: JovxWordmark(symbolSize: 23)),
          const SizedBox(height: 18),
          const CircleAvatar(
            radius: 38,
            child: Icon(
              Icons.person_outline,
              size: 38,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'أنت تستخدم التطبيق كزائر',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'تقدر تستكشف الشركاء والعروض والمتجر. سجّل الدخول لتظهر بطاقتك وتوفيرك ونقاطك وخدمة العملاء.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => CustomerHomeNavigation.goLogin(context),
            icon: const Icon(
              Icons.login,
            ),
            label: const Text(
              'تسجيل الدخول أو تفعيل البطاقة',
            ),
            style: FilledButton.styleFrom(
              minimumSize:
                  const Size.fromHeight(52),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons
                        .shield_outlined,
                  ),
                  title: const Text(
                    'الخصوصية والشروط',
                  ),
                  subtitle: const Text(
                    'سياسة الخصوصية وشروط الاستخدام',
                  ),
                  trailing:
                      const Icon(
                    Icons.chevron_left,
                  ),
                  onTap: () =>
                      Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const PrivacyHubScreen(
                        allowAccountDeletion:
                            false,
                      ),
                    ),
                  ),
                ),
                const Divider(
                  height: 1,
                ),
                ListTile(
                  leading: const Icon(
                    Icons.support_agent,
                  ),
                  title: const Text(
                    'خدمة العملاء',
                  ),
                  subtitle: const Text(
                    'المحادثات متاحة بعد تسجيل الدخول',
                  ),
                  trailing:
                      const Icon(
                    Icons.login,
                  ),
                  onTap: () =>
                      _guestSupportInfo(
                    context,
                  ),
                ),
                if (_profileDiagnosticsEnabled) ...[
                  const Divider(
                    height: 1,
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.monitor_heart_outlined,
                    ),
                    title: const Text(
                      'تشخيص التطبيق',
                    ),
                    subtitle: const Text(
                      'الاتصال، الكاش، الشبكة والإصدار',
                    ),
                    trailing: const Icon(
                      Icons.chevron_left,
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AppDiagnosticsScreen(
                          controller: controller,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        16,
        18,
        16,
        110,
      ),
      children: [
        const Center(child: JovxWordmark(symbolSize: 23)),
        const SizedBox(height: 14),
        const JovxV3PageIntro(
          title: 'حسابي',
          subtitle: 'إدارة حسابك وبيانات العضوية',
          padding: EdgeInsets.zero,
        ),
        const SizedBox(height: 10),
        JovxBrandPanel(
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: avatarBusy ? null : _showAvatarActions,
                      child: SizedBox.square(
                        dimension: 68,
                        child: m.avatarUrl.isNotEmpty
                            ? JovxCachedNetworkImage(
                                url: m.avatarUrl,
                                headers: jovxImageHeaders(m.avatarUrl),
                                width: 68,
                                height: 68,
                                fit: BoxFit.cover,
                                cacheWidth: 136,
                                cacheHeight: 136,
                                errorBuilder: () => const Icon(
                                  Icons.person,
                                  size: 29,
                                  color: JovxColors.emerald,
                                ),
                              )
                            : const Icon(
                                Icons.person,
                                size: 29,
                                color: JovxColors.emerald,
                              ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    end: -4,
                    bottom: -4,
                    child: CircleAvatar(
                      radius: 14.5,
                      backgroundColor:
                          JovxColors.mintSoft,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        tooltip: 'تغيير الصورة',
                        onPressed: avatarBusy
                            ? null
                            : _showAvatarActions,
                        icon: avatarBusy
                            ? const SizedBox.square(
                                dimension: 12,
                                child:
                                    CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color:
                                      JovxColors.evergreen,
                                ),
                              )
                            : const Icon(
                                Icons.camera_alt_outlined,
                                color:
                                    JovxColors.evergreen,
                                size: 15,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                m.name.isEmpty
                    ? 'عضو JOVX'
                    : m.name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                m.displayMemberNumber,
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  color: JovxColors.mint,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(JovxRadii.pill),
                ),
                child: Text(
                  'عضوية ${JovxMemberPresentation.stateLabel(m.membershipState)}',
                  style: const TextStyle(
                    color: JovxColors.mintSoft,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: _ProfileMetric(
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'توفيرك',
                      value:
                          '${JovxCurrency.formatSyp(controller.memberSavings)} SYP',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ProfileMetric(
                      icon: Icons.stars_rounded,
                      label: 'نقاطك',
                      value:
                          JovxCurrency.formatNumber(controller.pointsBalance),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ProfileMetric(
                      icon:
                          Icons.calendar_today_outlined,
                      label: 'يوم متبقٍ',
                      value:
                          '${m.daysRemaining}',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (avatarError.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            avatarError,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context)
                  .colorScheme
                  .error,
            ),
          ),
        ],
        const SizedBox(height: 12),
        ListTile(leading: const Icon(Icons.redeem), title: const Text('جوائزي اليومية'),
          subtitle: const Text('تفاصيل الجوائز ورموز الاستلام'),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DailyPrizesScreen()))),
        const _ProfileSectionTitle(
          title: 'قيمة العضوية',
          subtitle:
              'كل مزايا عضويتك بمكان واحد',
        ),
        const SizedBox(height: 9),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const _ProfileIcon(
                  Icons.receipt_long_outlined,
                  value: true,
                ),
                title: const Text(
                  'توفيري وسجل العمليات',
                ),
                subtitle: Text(
                  'شاهد سجل التوفير والعمليات',
                ),
                trailing: const Icon(
                  Icons.chevron_left,
                  color: JovxColors.emerald,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SavingsScreen(
                      controller: controller,
                    ),
                  ),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const _ProfileIcon(
                  Icons.stars_rounded,
                  value: true,
                ),
                title: const Text(
                  'النقاط والمكافآت',
                ),
                subtitle: Text(
                  'رصيدك وسجل النقاط والمكافآت',
                ),
                trailing: const Icon(
                  Icons.chevron_left,
                  color: JovxColors.emerald,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        PointsScreen(controller: controller, historyOnly: true),
                  ),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const _ProfileIcon(
                  Icons.shopping_bag_outlined,
                  value: true,
                ),
                title: const Text('طلباتي'),
                subtitle: const Text(
                  'طلبات المتجر ودكان الحارة وسجلها الأسبوعي',
                ),
                trailing: const Icon(
                  Icons.chevron_left,
                  color: JovxColors.emerald,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MyOrdersEntryScreen(
                      controller: controller,
                    ),
                  ),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const _ProfileIcon(
                  Icons.family_restroom,
                ),
                title: const Text('العائلة'),
                subtitle: Text(
                  m.isFamily
                      ? 'محفظة العائلة ومساهمتك الشخصية'
                      : 'إدارة الأفراد وتفاصيل التوفير العائلي',
                ),
                trailing: const Icon(
                  Icons.chevron_left,
                  color: JovxColors.emerald,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const FamilyScreen(),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const _ProfileSectionTitle(
          title: 'الحساب',
          subtitle:
              'بياناتك، الأمان والخصوصية',
        ),
        const SizedBox(height: 9),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const _ProfileIcon(
                  Icons.manage_accounts_outlined,
                ),
                title: const Text(
                  'بياناتي الشخصية',
                ),
                trailing: const Icon(
                  Icons.chevron_left,
                  color: JovxColors.emerald,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        AccountDetailsScreen(controller: controller),
                  ),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const _ProfileIcon(
                  Icons.security_outlined,
                ),
                title: const Text('الأمان والخصوصية'),
                subtitle: const Text(
                  'رمز PIN، الاسترداد، الخصوصية وحذف الحساب',
                ),
                trailing: const Icon(
                  Icons.chevron_left,
                  color: JovxColors.emerald,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AccountSecurityScreen(
                      identifier: m.displayMemberNumber != '—'
                          ? m.displayMemberNumber
                          : m.phone,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const _ProfileSectionTitle(
          title: 'المساعدة',
          subtitle:
              'الدعم وخيارات المساعدة',
        ),
        const SizedBox(height: 9),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const _ProfileIcon(
                  Icons.support_agent,
                ),
                title: const Text(
                  'خدمة العملاء',
                ),
                trailing: const Icon(
                  Icons.chevron_left,
                  color: JovxColors.emerald,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const SupportScreen(),
                  ),
                ),
              ),
              if (_profileDiagnosticsEnabled) ...[
                const Divider(height: 1),
                ListTile(
                  leading: const _ProfileIcon(
                    Icons.monitor_heart_outlined,
                  ),
                  title: const Text(
                    'تشخيص التطبيق',
                  ),
                  subtitle: const Text(
                    'الجلسة، الكاش وأزمنة الشبكة',
                  ),
                  trailing: const Icon(
                    Icons.chevron_left,
                    color: JovxColors.emerald,
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AppDiagnosticsScreen(
                        controller: controller,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: () async {
            if (!await confirmLogout(context) || !context.mounted) return;
            await controller.logout();
            if (context.mounted) CustomerHomeNavigation.goLogin(context);
          },
          icon: const Icon(Icons.logout),
          label: const Text('تسجيل الخروج'),
        ),
      ],
    );
  }
}


class _ProfileMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: JovxColors.mint, size: 17),
          const SizedBox(height: 4),
          SizedBox(
            height: 18,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 9.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileSectionTitle
    extends StatelessWidget {
  final String title;
  final String subtitle;

  const _ProfileSectionTitle({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: JovxColors.evergreen,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: const TextStyle(
            color: JovxColors.gray,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _ProfileIcon extends StatelessWidget {
  final IconData icon;
  final bool value;

  const _ProfileIcon(
    this.icon, {
    this.value = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: value ? JovxColors.mintSoft : JovxColors.softWhite,
        borderRadius:
            BorderRadius.circular(
          JovxRadii.sm,
        ),
      ),
      child: Icon(
        icon,
        color: value ? JovxColors.evergreen : JovxColors.emerald,
        size: 19,
      ),
    );
  }
}


String _avatarError(String code) {
  switch (code) {
    case 'AVATAR_TOO_LARGE':
      return 'الصورة كبيرة جدًا. اختر صورة أخرى.';
    case 'AVATAR_JPEG_REQUIRED':
    case 'AVATAR_INVALID_BASE64':
      return 'تعذر تجهيز الصورة بصيغة مناسبة.';
    case 'AVATAR_UPLOAD_FAILED':
    case 'AVATAR_PROFILE_UPDATE_FAILED':
      return 'تعذر حفظ صورة الحساب.';
    case 'MEMBER_ACCESS_REQUIRED':
      return 'تغيير الصورة متاح للعضو الأساسي فقط.';
    case 'NETWORK_TIMEOUT':
      return 'الاتصال بطيء. حاول مرة أخرى.';
    case 'NETWORK_ERROR':
      return 'تعذر الاتصال بالسيرفر.';
    default:
      return 'تعذر إكمال عملية الصورة.';
  }
}

