import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jovx_flutter_clean/core/design/jovx_colors.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_experience_utils.dart';

void main() {
  test('partner new badge remains limited to first 30 days', () {
    final partner = PartnerSummary(
      id: 'p1',
      slug: 'p1',
      name: 'Partner',
      category: 'Cafe',
      discount: 20,
      imageUrl: '',
      description: '',
      location: '',
      featured: false,
      createdAt: DateTime.now().subtract(
        const Duration(days: 10),
      ),
    );

    expect(partnerIsNew(partner), isTrue);
  });

  test('partner identity uses shared value color', () {
    expect(
      JovxColors.warmAccent,
      const Color(0xFFE4A93A),
    );
    expect(
      JovxColors.emerald,
      const Color(0xFF16C47F),
    );
  });
}
