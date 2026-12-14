import 'package:flutter/material.dart';

import '../../../../core/localization/jovx_partners_page_strings.dart';
import '../../../../core/widgets/jovx_error_state.dart';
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
    return JovxErrorState(
      title: title,
      message: message,
      onRetry: onRetry,
      retryEnabled: !loading,
      retryLabel: JovxPartnersPageStrings.retry,
    );
  }
}
