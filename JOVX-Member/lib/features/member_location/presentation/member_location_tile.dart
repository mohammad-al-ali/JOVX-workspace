import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/localization/jovx_member_location_strings.dart';
import '../data/api_member_location_repository.dart';
import 'member_location_controller.dart';
import 'member_location_screen.dart';

/// The account screen's row that opens the location page. The screen places it
/// inside one of its cards.
class MemberLocationTile extends StatefulWidget {
  const MemberLocationTile({super.key, required this.leading, this.controller});

  final Widget leading;

  /// Injected by tests; the row creates and owns one otherwise.
  final MemberLocationController? controller;

  @override
  State<MemberLocationTile> createState() => _MemberLocationTileState();
}

class _MemberLocationTileState extends State<MemberLocationTile> {
  late final MemberLocationController controller =
      widget.controller ?? MemberLocationController(repository: ApiMemberLocationRepository());

  @override
  void initState() {
    super.initState();
    controller.load();
  }

  @override
  void dispose() {
    if (widget.controller == null) controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => ListTile(
        key: const Key('member-location-row'),
        leading: widget.leading,
        title: const Text(JovxMemberLocationStrings.title),
        subtitle: Text(memberLocationSummary(controller)),
        trailing: const Icon(Icons.chevron_right, color: JovxColors.emerald),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => MemberLocationScreen(controller: controller)),
        ),
      ),
    );
  }
}
