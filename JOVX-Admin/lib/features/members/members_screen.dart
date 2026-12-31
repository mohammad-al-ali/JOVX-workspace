import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_load_problem.dart';
import '../../widgets/admin_search_row.dart';
import '../../widgets/admin_widgets.dart';
import '../records/source_records_screen.dart';
import 'domain/member_directory.dart';
import 'member_directory_providers.dart';
import 'presentation/member_file_screen.dart';
import 'presentation/member_filter_sheet.dart';
import 'presentation/member_strings.dart';
import 'presentation/members_list_controller.dart';

/// The staff list of members on `GET /admin/members`: search on the server,
/// and filter on the server.
class MembersScreen extends StatefulWidget {
  const MembersScreen({
    super.key,
    this.members,
    this.repository,
    this.canWrite = false,
    this.canReview = false,
    this.canDelete = false,
    this.recordsOnly = false,
  });

  /// Tests pass their own; otherwise the Spring repository from the scope.
  final MemberDirectoryRepository? members;

  /// Only for [recordsOnly]: the member's records still read the old server.
  final AdminRepository? repository;
  final bool canWrite, canReview, canDelete;
  final bool recordsOnly;
  @override
  State<MembersScreen> createState() => MembersScreenState();
}

class MembersScreenState extends State<MembersScreen> {
  final search = TextEditingController();
  late final MemberDirectoryRepository _members =
      widget.members ??
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(memberDirectoryRepositoryProvider);
  late final MembersListController controller = MembersListController(_members)
    ..addListener(_changed);
  Timer? debounce;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    controller
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// Kept for parents that refresh the embedded list.
  Future<void> load() async {
    if (!mounted) return;
    debounce?.cancel();
    await controller.load(search.text);
  }

  void searchChanged(String value) {
    controller.typing();
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 350), load);
  }

  void clearSearch() {
    search.clear();
    load();
  }

  Future<void> showFilter(MemberFilter filter) async {
    debounce?.cancel();
    await controller.show(filter, query: search.text);
  }

  Future<void> chooseFilter() async {
    final chosen = await showMemberFilterSheet(context, controller.filter);
    if (chosen != null && mounted) await showFilter(chosen);
  }

  Future<void> open(MemberRow row) async {
    final legacy = widget.repository;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => widget.recordsOnly && legacy != null
            ? SourceRecordsScreen.member(
                legacy,
                row.id,
                row.name.isEmpty ? MemberStrings.member : row.name,
              )
            : MemberDetailsScreen(
                members: _members,
                memberId: row.id,
                canWrite: widget.canWrite,
                canReview: widget.canReview,
                canDelete: widget.canDelete,
              ),
      ),
    );
    if (mounted) await load();
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final rows = c.rows;
    final failure = c.failure;
    final error = failure == null ? '' : MemberStrings.listFailure(failure);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: AdminSearchRow(
            controller: search,
            hintText: MemberStrings.searchLabel,
            clearTooltip: MemberStrings.clearSearch,
            filterTooltip: MemberStrings.filterTooltip,
            onChanged: searchChanged,
            onSubmitted: load,
            onClear: clearSearch,
            filterCount: c.filter == MemberFilter.all ? 0 : 1,
            onFilter: chooseFilter,
          ),
        ),
        // The filter in use, named and removable.
        if (c.filter != MemberFilter.all)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: InputChip(
                label: Text(MemberStrings.filter(c.filter)),
                onDeleted: () => showFilter(MemberFilter.all),
              ),
            ),
          ),
        if (c.loading) const LinearProgressIndicator(minHeight: 2),
        if (error.isNotEmpty && c.rows.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: Text(MemberStrings.stale(error))),
                TextButton(
                  onPressed: c.loading ? null : load,
                  child: const Text(MemberStrings.retry),
                ),
              ],
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: load,
            child: rows.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      if (error.isNotEmpty && c.rows.isEmpty)
                        AdminLoadProblem(
                          message: error,
                          onRetry: c.loading ? null : load,
                        )
                      else if (!c.loading)
                        const EmptyState(MemberStrings.empty),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    // The server answers a blank search with the newest
                    // members only; the last line says so.
                    itemCount: rows.length + (search.text.trim().isEmpty ? 1 : 0),
                    itemBuilder: (context, index) => index == rows.length
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              MemberStrings.recentOnly,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          )
                        : _MemberRowCard(
                            key: ValueKey(rows[index].id),
                            row: rows[index],
                            onTap: () => open(rows[index]),
                          ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _MemberRowCard extends StatelessWidget {
  const _MemberRowCard({super.key, required this.row, required this.onTap});

  final MemberRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      onTap: onTap,
      leading: CircleAvatar(
        child: Text(
          row.name.isEmpty ? MemberStrings.noInitial : row.name.characters.first,
        ),
      ),
      title: Text(
        row.name.isEmpty ? MemberStrings.noName : row.name,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(row.memberNumber, textDirection: TextDirection.ltr),
          Text(row.phone, textDirection: TextDirection.ltr),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AdminStatusChip(
                row.state.name,
                label: MemberStrings.state(row.state),
              ),
              if (row.cardStatus == MemberCardStatus.suspended)
                const AdminStatusChip(
                  'blocked',
                  label: MemberStrings.cardSuspended,
                ),
              Text(MemberStrings.expiry(dateText(row.expiresAt))),
            ],
          ),
          if (!row.claimed) const Text(MemberStrings.notClaimed),
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
    ),
  );
}
