import 'package:flutter/material.dart';

import '../theme/admin_tokens.dart';
import 'admin_focus.dart';

/// Identity comes from the signed-in staff response, never the selected tab.
class AdminStaffBanner extends StatelessWidget {
  const AdminStaffBanner({super.key, required this.focus});
  final AdminFocus focus;

  String get description => switch (focus) {
    AdminFocus.administratorOne || AdminFocus.administratorTwo => 'صلاحيات كاملة لجميع أقسام الإدارة',
    AdminFocus.grocery => 'متابعة طلبات دكان الحارة',
    AdminFocus.pointsStore => 'طلبات ومنتجات ومخزون النقاط',
    AdminFocus.commerce => 'طلبات المتجر العام ومنتجاته وشركاؤه',
    AdminFocus.membershipSupport => 'تفعيل البطاقات ومتابعة الأعضاء',
  };

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AdminPalette.brandHighlight,
          AdminPalette.forest,
          AdminPalette.brandShadow,
        ],
      ),
      border: Border.all(
        color: AdminPalette.gold.withValues(alpha: .60),
        width: .8,
      ),
      boxShadow: [
        BoxShadow(
          color: AdminPalette.gold.withValues(alpha: .13),
          blurRadius: 12,
          spreadRadius: .5,
        ),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final largeText = MediaQuery.textScalerOf(context).scale(16) > 21;
          final artSize = largeText
              ? 58.0
              : constraints.maxWidth < 310
              ? 76.0
              : 98.0;
          return Row(
            textDirection: TextDirection.rtl,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'أهلًا، مسؤول ${focus.username}',
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                        fontFamily: 'IBMPlexSansArabic',
                        fontFamilyFallback: ['IBMPlexSans'],
                        color: AdminPalette.mint,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      focus.label,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                        fontFamily: 'IBMPlexSansArabic',
                        fontFamilyFallback: ['IBMPlexSans'],
                        color: Colors.white,
                        fontSize: 20,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      description,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                        fontFamily: 'IBMPlexSansArabic',
                        fontFamilyFallback: ['IBMPlexSans'],
                        color: AdminPalette.mint,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ExcludeSemantics(
                child: _StaffArtwork(focus: focus, size: artSize),
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// Reuse only the illustrations from the approved sheet. Text is rendered
/// natively above so Arabic remains readable with device text scaling.
class _StaffArtwork extends StatelessWidget {
  const _StaffArtwork({required this.focus, required this.size});
  final AdminFocus focus;
  final double size;
  @override
  Widget build(BuildContext context) {
    if (focus.isFullAdministrator) {
      return CircleAvatar(radius: size / 2, backgroundColor: AdminPalette.mint,
        child: Icon(Icons.admin_panel_settings_outlined, size: size * .55, color: AdminPalette.forest));
    }
    final top = switch (focus) {
      AdminFocus.administratorOne || AdminFocus.administratorTwo => 0.0,
      AdminFocus.grocery => 146.0,
      AdminFocus.pointsStore => 475.0,
      AdminFocus.commerce => 804.0,
      AdminFocus.membershipSupport => 1132.0,
    };
    final icon = switch (focus) {
      AdminFocus.administratorOne || AdminFocus.administratorTwo => Icons.admin_panel_settings_outlined,
      AdminFocus.grocery => Icons.shopping_bag_outlined,
      AdminFocus.pointsStore => Icons.star_rounded,
      AdminFocus.commerce => Icons.storefront_outlined,
      AdminFocus.membershipSupport => Icons.support_agent,
    };
    final scale = size / 280;
    return ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(
                color: AdminPalette.mint,
                child: Icon(icon, color: AdminPalette.forest, size: size * .5),
              ),
            ),
            Positioned(
              left: -70 * scale,
              top: -top * scale,
              width: 1024 * scale,
              height: 1536 * scale,
              child: Image.asset(
                'assets/branding/staff_banner_art.png',
                width: 1024 * scale,
                height: 1536 * scale,
                fit: BoxFit.fill,
                cacheWidth: 1024,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
