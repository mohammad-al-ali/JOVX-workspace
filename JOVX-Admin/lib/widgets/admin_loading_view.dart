import 'package:flutter/material.dart';

import 'admin_common_strings.dart';

/// The one full-view loading look: a centred spinner.
///
/// Use it while a screen has nothing to show yet. Reloading a list that
/// already has rows keeps the rows (pull-to-refresh), it does not use this.
class AdminLoadingView extends StatelessWidget {
  const AdminLoadingView({super.key});

  @override
  Widget build(BuildContext context) => const Center(
    child: CircularProgressIndicator(
      semanticsLabel: AdminCommonStrings.loading,
    ),
  );
}
