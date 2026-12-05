import 'package:flutter/material.dart';

import '../../../../core/localization/jovx_partners_page_strings.dart';
import '../../../../core/widgets/jovx_skeleton.dart';

class PartnersLoadingCard extends StatelessWidget {
  const PartnersLoadingCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Row(
          children: [
            Expanded(child: JovxSkeletonBar(height: 206, radius: 22)),
            SizedBox(width: 10),
            Expanded(child: JovxSkeletonBar(height: 206, radius: 22)),
          ],
        ),
        SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: JovxSkeletonBar(height: 206, radius: 22)),
            SizedBox(width: 10),
            Expanded(child: JovxSkeletonBar(height: 206, radius: 22)),
          ],
        ),
      ],
    );
  }
}

class PartnersErrorCard extends StatelessWidget {
  final String title;
  final String message;
  final bool loading;
  final VoidCallback onRetry;

  const PartnersErrorCard({
    super.key,
    this.title = JovxPartnersPageStrings.loadFailedTitle,
    required this.message,
    required this.loading,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            const Icon(Icons.cloud_off_outlined, size: 36),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: loading ? null : onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text(JovxPartnersPageStrings.retry),
            ),
          ],
        ),
      ),
    );
  }
}
