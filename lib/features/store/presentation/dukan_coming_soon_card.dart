import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../../core/design/jovx_radius.dart';

/// A local, offline teaser. The existing store route remains available for status.
class DukanComingSoonCard extends StatelessWidget {
  const DukanComingSoonCard({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'مفاجأة، دكان الحارة شارف على الافتتاح',
      child: Material(
        color: const Color(0xFF084B35),
        borderRadius: BorderRadius.circular(JovxRadii.xl),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Stack(
            children: [
              Positioned.fill(
                child: ExcludeSemantics(
                  child: ImageFiltered(
                    imageFilter: ui.ImageFilter.blur(sigmaX: 7, sigmaY: 7),
                    child: Image.asset(
                      'assets/visual_identity/dukan_al_hara_banner_v01742.webp',
                      fit: BoxFit.cover,
                      alignment: Alignment.centerRight,
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerRight,
                      end: Alignment.centerLeft,
                      colors: [
                        const Color(0xFF053D2B).withValues(alpha: .94),
                        const Color(0xFF053D2B).withValues(alpha: .45),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(22),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE6C16B),
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: const Text(
                              'مفاجأة',
                              style: TextStyle(
                                color: Color(0xFF083E2D),
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'دكان الحارة',
                            style: TextStyle(
                              color: Color(0xFFFFF6DF),
                              fontWeight: FontWeight.w700,
                              fontSize: 26,
                            ),
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'شارف على الافتتاح',
                            style: TextStyle(
                              color: Color(0xFFF4DCA1),
                              fontWeight: FontWeight.w400,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'شي حلو عم يتحضّر لحارتنا…',
                            style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w400,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: Color(0xFFF4DCA1),
                      size: 32,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
