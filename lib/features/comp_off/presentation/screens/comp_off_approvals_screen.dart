import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lms/core/theme/app_design.dart';
import 'package:lms/features/comp_off/data/models/comp_off_entry.dart';
import 'package:lms/features/comp_off/presentation/providers/comp_off_approvals_provider.dart';
import 'package:lms/features/comp_off/presentation/providers/my_comp_off_provider.dart';
import 'package:lms/features/comp_off/presentation/widgets/comp_off_entry_tile.dart';
import 'package:lms/features/comp_off/presentation/widgets/reject_comp_off_dialog.dart';
import 'package:lms/features/home/presentation/widgets/app_drawer.dart';
import 'package:lms/shared/widgets/app_bar.dart';
import 'package:lms/shared/widgets/app_form_widgets.dart';

/// Counts for All / Pending / Approved / Rejected filter chips.
/// Backend may return `credited` for approved claims — treat it as approved
/// (same as [CompOffEntry.managerStatusLabel]).
final _compOffApprovalsCountsProvider =
    FutureProvider.autoDispose<Map<String, int>>((ref) async {
  final entries = await ref.read(compOffApiProvider).getClaims(status: 'all');
  final counts = <String, int>{
    'all': entries.length,
    'pending': 0,
    'approved': 0,
    'rejected': 0,
  };
  for (final entry in entries) {
    switch (entry.status.toLowerCase()) {
      case 'pending':
        counts['pending'] = (counts['pending'] ?? 0) + 1;
      case 'rejected':
        counts['rejected'] = (counts['rejected'] ?? 0) + 1;
      case 'approved':
      case 'credited':
        counts['approved'] = (counts['approved'] ?? 0) + 1;
    }
  }
  return counts;
});

class CompOffApprovalsScreen extends ConsumerWidget {
  const CompOffApprovalsScreen({super.key});

  static const _filters = [
    ('all', 'All'),
    ('pending', 'Pending'),
    ('approved', 'Approved'),
    ('rejected', 'Rejected'),
  ];

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(_compOffApprovalsCountsProvider);
    await ref.read(compOffApprovalsProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canOpen = ref.watch(compOffApprovalsMenuVisibleProvider);
    final filter = ref.watch(compOffApprovalsFilterProvider);
    final async = ref.watch(compOffApprovalsProvider);
    final counts = ref.watch(_compOffApprovalsCountsProvider).asData?.value;
    final scrollPhysics = defaultTargetPlatform == TargetPlatform.iOS
        ? const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics())
        : const AlwaysScrollableScrollPhysics();

    return Scaffold(
      backgroundColor: AppColors.bg,
      drawer: const AppDrawer(),
      appBar: AppAppBar(
        title: 'Comp-Off Approvals',
        showBack: false,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => _refresh(ref),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: !canOpen
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'You do not have permission to approve Comp-Off claims.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm + 4,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: Column(
                    children: [
                      const AppHeroBanner(
                        icon: Icons.rule_folder_outlined,
                        title: 'Comp-Off approval queue',
                        message:
                            'Approve or reject Comp-Off claims from your team. Rejection requires a reason.',
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final f in _filters) ...[
                              AppFilterChip(
                                label: counts == null
                                    ? f.$2
                                    : '${f.$2} (${counts[f.$1] ?? 0})',
                                selected: filter == f.$1,
                                onSelected: (_) => ref
                                    .read(
                                      compOffApprovalsFilterProvider.notifier,
                                    )
                                    .select(f.$1),
                              ),
                              const SizedBox(width: 8),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: async.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => RefreshIndicator(
                      onRefresh: () => _refresh(ref),
                      child: ListView(
                        physics: scrollPhysics,
                        padding: appScreenPadding,
                        children: [
                          AppHeroBanner(
                            icon: Icons.error_outline_rounded,
                            title: 'Unable to load claims',
                            message:
                                e.toString().replaceAll('Exception: ', ''),
                          ),
                        ],
                      ),
                    ),
                    data: (entries) {
                      if (entries.isEmpty) {
                        return RefreshIndicator(
                          onRefresh: () => _refresh(ref),
                          child: ListView(
                            physics: scrollPhysics,
                            padding: appScreenPadding,
                            children: [
                              SizedBox(
                                height:
                                    MediaQuery.sizeOf(context).height * 0.25,
                              ),
                              Center(
                                child: Text(
                                  'No Comp-Off claims for this filter.',
                                  style: TextStyle(color: AppColors.muted),
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return RefreshIndicator(
                        onRefresh: () => _refresh(ref),
                        child: ListView.builder(
                          physics: scrollPhysics,
                          padding: appScreenPadding,
                          itemCount: entries.length,
                          itemBuilder: (context, index) {
                            final entry = entries[index];
                            return CompOffEntryTile(
                              entry: entry,
                              showEmployee: true,
                              trailing: entry.status == 'pending'
                                  ? _actions(context, ref, entry)
                                  : null,
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _actions(BuildContext context, WidgetRef ref, CompOffEntry entry) {
    final busy = ref.watch(compOffBusyIdProvider) == entry.id;

    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: busy
                ? null
                : () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Approve Comp-Off'),
                        content: Text(
                          'Approve claim for ${entry.user?.name ?? 'employee'} on ${entry.workDate}?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Approve'),
                          ),
                        ],
                      ),
                    );
                    if (ok != true) return;
                    final done = await ref
                        .read(compOffApprovalsProvider.notifier)
                        .approve(entry.id);
                    if (done) {
                      ref.invalidate(_compOffApprovalsCountsProvider);
                    }
                  },
            icon: const Icon(Icons.check_rounded, size: 18),
            label: const Text('Approve'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: busy
                ? null
                : () async {
                    final reason = await showRejectCompOffDialog(
                      context,
                      entry: entry,
                    );
                    if (reason == null || reason.trim().isEmpty) return;
                    final done = await ref
                        .read(compOffApprovalsProvider.notifier)
                        .reject(entry.id, reason);
                    if (done) {
                      ref.invalidate(_compOffApprovalsCountsProvider);
                    }
                  },
            icon: const Icon(Icons.close_rounded, size: 18),
            label: const Text('Reject'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: BorderSide(color: AppColors.danger.withValues(alpha: 0.5)),
            ),
          ),
        ),
      ],
    );
  }
}
