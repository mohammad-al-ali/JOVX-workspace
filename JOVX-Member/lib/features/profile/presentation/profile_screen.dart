import '../../app_update/presentation/app_update_tile.dart';
import '../../../core/localization/jovx_shell_strings.dart';
import 'profile_guest_body.dart';
import '../../../core/localization/jovx_language_tile.dart';
import '../../../core/localization/jovx_locale.dart';
import '../../../core/widgets/jovx_brand_panel.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_brand_stats.dart';
import '../../../core/design/jovx_typography.dart';

import 'dart:async';
import '../../../core/router/customer_home_navigation.dart';
import '../../../core/router/logout_confirmation.dart';

import 'package:flutter/material.dart';
import 'package:jovx_image_upload/jovx_image_upload.dart';
import '../../member_location/presentation/member_location_tile.dart';

import '../../../core/app/jovx_controller.dart';
import '../../member/data/member_repository.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_image_headers.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../../core/utils/jovx_member_presentation.dart';
import '../../../core/media/member_image_uploads.dart';
import '../../../core/platform/native_image_picker.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../account/presentation/account_details_screen.dart';
import '../../account/presentation/account_security_screen.dart';
import '../../family/presentation/family_screen.dart';
import '../../../core/widgets/holder_only_sheet.dart';
import '../../points/presentation/points_screen.dart';
import '../../savings/presentation/savings_screen.dart';
import '../../support/presentation/support_screen.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_family_strings.dart';
import '../../../core/localization/jovx_security_strings.dart';
import '../../../core/localization/jovx_sign_out_strings.dart';
import '../../../core/localization/jovx_l10n.dart';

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
    _initialMemberLoadPending =
        controller.loggedIn && controller.member == null;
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
      unawaited(controller.refreshPointsBalance());
    } finally {
      if (mounted && _initialMemberLoadPending) {
        setState(() => _initialMemberLoadPending = false);
      }
    }
  }

  Future<void> _retryMemberLoad() async {
    await controller.refreshMember();
    if (!mounted || !controller.loggedIn || controller.member == null) return;
    unawaited(controller.refreshPointsBalance());
    unawaited(controller.refreshSavings());
  }

  Future<void> uploadAvatar({bool camera = false}) async {
    if (avatarBusy) return;
    final ConfirmedImage? image;
    try {
      image = await pickImageWithPreview(
        context,
        pick: () => camera
            ? picker.captureJpegDataUri(
                square: true,
                maxBytes: 900000,
                maxDimension: 1024,
              )
            : picker.pickJpegDataUri(
                square: true,
                maxBytes: 900000,
                maxDimension: 1024,
              ),
        spec: MemberImageUploads.avatar,
        confirmLabel: ImageUploadStrings.upload,
      );
    } on NativeImagePickerException {
      if (mounted) {
        setState(
          () => avatarError = camera
              ? jovxL10n.avatarCameraFailed
              : jovxL10n.avatarGalleryFailed,
        );
      }
      return;
    }
    if (image == null || !mounted) return;

    avatarBusy = true;
    avatarError = '';
    setState(() {});
    try {
      await controller.memberRepo.uploadAvatar(image.value);
      await controller.refreshMember();
    } on JovxApiException catch (e) {
      avatarError = _avatarError(e.code);
    } catch (_) {
      avatarError = jovxL10n.avatarUploadFailed;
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
                title: Text(jovxL10n.avatarTakePhoto),
                onTap: () => Navigator.pop(context, 'camera'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(jovxL10n.avatarChooseFromGallery),
                onTap: () => Navigator.pop(context, 'gallery'),
              ),
              if (hasAvatar)
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: Text(jovxL10n.avatarDelete),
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
    final approved = await showJovxConfirm(
      context,
      title: jovxL10n.avatarDeleteTitle,
      body: jovxL10n.avatarDeleteBody,
      confirmText: jovxL10n.avatarDelete,
      cancelText: jovxL10n.commonBack,
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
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
      avatarError = jovxL10n.avatarDeleteFailed;
    } finally {
      avatarBusy = false;
      if (mounted) setState(() {});
    }
  }

  void _showHolderOnly() => unawaited(showHolderOnlySheet(context));

  /// A row of the card holder's that a family member sees locked.
  Widget _lockedTile(Key key, IconData icon, String title, {String? subtitle}) =>
      ListTile(
        key: key,
        leading: _ProfileIcon(icon),
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle),
        trailing: const Icon(
          Icons.lock_outline_rounded,
          color: JovxColors.gray,
          size: 20,
        ),
        onTap: _showHolderOnly,
      );

  /// The security screen: the holder's full one, or the family member's
  /// PIN-only one. A changed PIN ends the session and goes to sign-in.
  void _openSecurity(MemberSnapshot m, {bool pinOnly = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AccountSecurityScreen(
          pinOnly: pinOnly,
          identifier: m.displayMemberNumber != '—'
              ? m.displayMemberNumber
              : m.phone,
          onPinChanged: () async {
            // Close the security screens first: sign-in replaces the home below them.
            // The PIN page covers the shell (it is on the
            // root navigator), so both stacks are closed.
            Navigator.of(
              context,
              rootNavigator: true,
            ).popUntil((route) => route.isFirst);
            Navigator.of(context).popUntil((route) => route.isFirst);
            await controller.logout();
            if (context.mounted) CustomerHomeNavigation.goLogin(context);
          },
        ),
      ),
    );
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
    // With a member the green panel runs under the status bar like Home's
    // (owner request 2026-12-13), the member bar pinned over it; every other
    // state (loading, failure, guest) has the bar on a light page.
    return Scaffold(
      backgroundColor: JovxColors.softWhite,
      body: SafeArea(top: false, child: content),
    );
  }

  /// A page of the light kind with the member bar above it.
  Widget _lightPage(Widget body) => Column(
    children: [
      JovxMemberBar(title: JovxShellStrings.accountTooltip),
      Expanded(child: body),
    ],
  );

  Widget _buildMemberLoadFailure(BuildContext context) {
    final message = controller.memberLoadError;
    final code = controller.memberLoadErrorCode;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 40),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(JovxSpacing.ml),
            child: Column(
              children: [
                const Icon(Icons.cloud_off_outlined, size: 42),
                const SizedBox(height: 14),
                Text(
                  jovxL10n.profileLoadFailedTitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  message.isEmpty
                      ? jovxL10n.profileLoadFailedBody
                      : message,
                  textAlign: TextAlign.center,
                ),
                if (code.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SelectableText(
                    jovxL10n.profileDiagnosticCode(code),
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
                    label: Text(jovxL10n.commonRetry),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: Text(jovxL10n.profileBackHome),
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
        return _lightPage(_buildMemberLoadFailure(context));
      }
      return _lightPage(
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 110),
          children: const [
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
        ),
      );
    }
    if (m == null) {
      return _lightPage(ProfileGuestBody(controller: controller));
    }

    final family = controller.isFamilyAccount;
    return JovxBarOverGreen(
      title: JovxShellStrings.accountTooltip,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          JovxBrandTopPanel(
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Material(
                      color: Colors.white,
                      shape: const CircleBorder(
                        side: BorderSide(color: jovxBrandGold, width: 2),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        // The picture is the card holder's (`/member/avatar`): a
                        // family member's tap opens the holder-only sheet.
                        onTap: family
                            ? _showHolderOnly
                            : avatarBusy
                            ? null
                            : _showAvatarActions,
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
                          backgroundColor: JovxColors.mintSoft,
                          child: IconButton(
                            key: const Key('profile-avatar-badge'),
                            padding: EdgeInsets.zero,
                            tooltip: jovxL10n.avatarChange,
                            onPressed: family
                                ? _showHolderOnly
                                : avatarBusy
                                ? null
                                : _showAvatarActions,
                            icon: avatarBusy
                                ? const SizedBox.square(
                                    dimension: 12,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: JovxColors.evergreen,
                                    ),
                                  )
                                : const Icon(
                                    Icons.camera_alt_outlined,
                                    color: JovxColors.evergreen,
                                    size: 15,
                                  ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  m.name.isEmpty ? jovxL10n.commonMemberFallback : m.name,
                  textAlign: TextAlign.center,
                  style: JovxTypography.title.copyWith(
                    color: jovxBrandCream,
                    fontSize: 19.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  m.displayMemberNumber,
                  textDirection: TextDirection.ltr,
                  style: JovxTypography.label.copyWith(
                    color: jovxBrandGold,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: jovxBrandCream.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(JovxRadii.pill),
                  ),
                  child: Text(
                    jovxL10n.profileMembershipState(JovxMemberPresentation.stateLabel(m.membershipState)),
                    style: JovxTypography.caption.copyWith(
                      color: jovxBrandCream,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                JovxBrandStatStrip(
                  key: const Key('profile-stats'),
                  stats: [
                    JovxBrandStat(
                      icon: Icons.account_balance_wallet_outlined,
                      label: jovxL10n.profileYourSavings,
                      value:
                          jovxL10n.commonAmountSyp(JovxCurrency.formatSyp(controller.memberSavings)),
                    ),
                    JovxBrandStat(
                      icon: Icons.stars_rounded,
                      label: jovxL10n.profileYourPoints,
                      value: JovxCurrency.formatNumber(
                        controller.pointsBalance,
                      ),
                    ),
                    JovxBrandStat(
                      icon: Icons.calendar_month_outlined,
                      label: jovxL10n.commonDayLeft,
                      value: '${m.daysRemaining < 0 ? 0 : m.daysRemaining}',
                    ),
                  ],
                ),
                if (family) ...[
                  const SizedBox(height: 8),
                  Text(
                    JovxFamilyStrings.pointsGoToHolder,
                    key: const Key('profile-points-holder-note'),
                    textAlign: TextAlign.center,
                    style: JovxTypography.caption.copyWith(
                      color: jovxBrandCream,
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (avatarError.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    avatarError,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                _ProfileSectionTitle(
                  title: jovxL10n.profileMembershipValue,
                  subtitle: jovxL10n.profileBenefitsInOnePlace,
                ),
                const SizedBox(height: 9),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const _ProfileIcon(Icons.receipt_long_outlined),
                        title: Text(jovxL10n.profileSavingsAndHistory),
                        subtitle: Text(jovxL10n.profileSavingsAndHistoryHint),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: JovxColors.emerald,
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                SavingsScreen(controller: controller),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const _ProfileIcon(Icons.stars_rounded),
                        title: Text(jovxL10n.profilePointsAndRewards),
                        subtitle: Text(
                          family
                              ? JovxFamilyStrings.pointsRowSubtitle
                              : jovxL10n.profilePointsAndRewardsHint,
                        ),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: JovxColors.emerald,
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            // A family member has no ledger: the balance page.
                            builder: (_) => PointsScreen(
                              controller: controller,
                              historyOnly: !family,
                            ),
                          ),
                        ),
                      ),
                      // The family page is the card holder's: a family member
                      // never sees it.
                      if (!family) ...[
                        const Divider(height: 1),
                        ListTile(
                          key: const Key('profile-family-row'),
                          leading: const _ProfileIcon(Icons.family_restroom),
                          title: Text(jovxL10n.profileFamily),
                          subtitle: Text(
                            jovxL10n.profileFamilyHint,
                          ),
                          trailing: const Icon(
                            Icons.chevron_right,
                            color: JovxColors.emerald,
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => FamilyScreen(
                                memberNumber: m.memberNumber,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _ProfileSectionTitle(
                  title: jovxL10n.profileAccount,
                  subtitle: jovxL10n.profileAccountHint,
                ),
                const SizedBox(height: 9),
                Card(
                  child: Column(
                    children: [
                      if (jovxOffersLanguageChoice) ...[
                        JovxLanguageTile(
                          controller: controller,
                          leading: const _ProfileIcon(Icons.language),
                        ),
                        const Divider(height: 1),
                      ],
                      // A family member changes only his own PIN; everything else
                      // here is the card holder's: shown, locked.
                      if (family) ...[
                        _lockedTile(
                          const Key('profile-locked-details'),
                          Icons.manage_accounts_outlined,
                          jovxL10n.accountPersonalData,
                        ),
                        const Divider(height: 1),
                        ListTile(
                          key: const Key('profile-family-security'),
                          leading: const _ProfileIcon(Icons.lock_reset),
                          title: Text(JovxSecurityStrings.changePinTitle),
                          subtitle: Text(
                            JovxSecurityStrings.changePinSubtitle,
                          ),
                          trailing: const Icon(
                            Icons.chevron_right,
                            color: JovxColors.emerald,
                          ),
                          onTap: () => _openSecurity(m, pinOnly: true),
                        ),
                        const Divider(height: 1),
                        _lockedTile(
                          const Key('profile-locked-privacy'),
                          Icons.shield_outlined,
                          JovxFamilyStrings.accountPrivacyTitle,
                          subtitle: JovxFamilyStrings.accountPrivacySubtitle,
                        ),
                        const Divider(height: 1),
                        _lockedTile(
                          const Key('profile-locked-delete'),
                          Icons.delete_forever_outlined,
                          JovxFamilyStrings.deleteAccountRow,
                        ),
                      ] else ...[
                        ListTile(
                          leading: const _ProfileIcon(
                            Icons.manage_accounts_outlined,
                          ),
                          title: Text(jovxL10n.accountPersonalData),
                          trailing: const Icon(
                            Icons.chevron_right,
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
                          leading: const _ProfileIcon(Icons.security_outlined),
                          title: Text(jovxL10n.accountSecurityPrivacy),
                          subtitle: Text(
                            jovxL10n.profileSecurityHint,
                          ),
                          trailing: const Icon(
                            Icons.chevron_right,
                            color: JovxColors.emerald,
                          ),
                          onTap: () => _openSecurity(m),
                        ),
                        const Divider(height: 1),
                        const MemberLocationTile(
                          leading: _ProfileIcon(Icons.location_on_outlined),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _ProfileSectionTitle(
                  title: jovxL10n.profileHelp,
                  subtitle: jovxL10n.profileHelpHint,
                ),
                const SizedBox(height: 9),
                Card(
                  child: Column(
                    children: [
                      if (family) ...[
                        _lockedTile(
                          const Key('profile-locked-support'),
                          Icons.support_agent,
                          jovxL10n.commonCustomerService,
                        ),
                        const Divider(height: 1),
                      ] else ...[
                        ListTile(
                          leading: const _ProfileIcon(Icons.support_agent),
                          title: Text(jovxL10n.commonCustomerService),
                          trailing: const Icon(
                            Icons.chevron_right,
                            color: JovxColors.emerald,
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SupportScreen(),
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                      ],
                      const AppUpdateTile(
                        leading: _ProfileIcon(Icons.system_update_outlined),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () async {
                    if (!await confirmLogout(context) || !context.mounted)
                      return;
                    await controller.logout();
                    if (context.mounted)
                      CustomerHomeNavigation.goLogin(context);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: JovxColors.error,
                    side: BorderSide(
                      color: JovxColors.error.withValues(alpha: .45),
                    ),
                  ),
                  icon: const Icon(Icons.logout),
                  label: Text(JovxSignOutStrings.confirm),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileSectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _ProfileSectionTitle({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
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
          style: const TextStyle(color: JovxColors.gray, fontSize: 11),
        ),
      ],
    );
  }
}

class _ProfileIcon extends StatelessWidget {
  final IconData icon;

  const _ProfileIcon(this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: JovxColors.mintSoft,
        borderRadius: BorderRadius.circular(JovxRadii.sm),
      ),
      child: Icon(icon, color: JovxColors.evergreen, size: 19),
    );
  }
}

String _avatarError(String code) {
  switch (code) {
    case 'IMAGE_TOO_LARGE':
      return jovxL10n.avatarTooLarge;
    case 'IMAGE_TYPE_NOT_ALLOWED':
    case 'IMAGE_UNREADABLE':
      return jovxL10n.avatarBadFormat;
    case 'IMAGE_STORAGE_FAILED':
    case 'IMAGE_STORAGE_NOT_CONFIGURED':
      return jovxL10n.avatarSaveFailed;
    case 'AVATAR_CHANGE_LIMIT':
      return jovxL10n.avatarDailyLimit;
    case 'AVATAR_UPLOAD_IN_PROGRESS':
    case 'IMAGE_PROCESSING_BUSY':
    case 'IMAGE_UPLOAD_IN_PROGRESS':
      return jovxL10n.errorServiceBusy;
    case 'NETWORK_TIMEOUT':
      return jovxL10n.errorSlowConnection;
    case 'NETWORK_ERROR':
      return jovxL10n.errorServerUnreachableShort;
    default:
      return jovxL10n.avatarActionFailed;
  }
}
