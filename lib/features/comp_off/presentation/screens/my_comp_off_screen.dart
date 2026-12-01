import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lms/core/theme/app_design.dart';
import 'package:lms/features/comp_off/data/models/comp_off_entry.dart';
import 'package:lms/features/comp_off/data/models/comp_off_summary.dart';
import 'package:lms/features/comp_off/presentation/providers/my_comp_off_provider.dart';
import 'package:lms/features/comp_off/presentation/widgets/comp_off_entry_tile.dart';
import 'package:lms/features/home/presentation/widgets/app_drawer.dart';
import 'package:lms/shared/widgets/app_bar.dart';
import 'package:lms/shared/widgets/app_form_widgets.dart';

class MyCompOffScreen extends ConsumerStatefulWidget {
  const MyCompOffScreen({super.key});

  @override
  ConsumerState<MyCompOffScreen> createState() => _MyCompOffScreenState();
}

class _MyCompOffScreenState extends ConsumerState<MyCompOffScreen> {
  final Set<String> _selected = <String>{};

  ScrollPhysics get _scrollPhysics => defaultTargetPlatform == TargetPlatform.iOS
      ? const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics())
      : const AlwaysScrollableScrollPhysics();

  void _toggle(String id, bool value) {
    setState(() {
      if (value) {
        _selected.add(id);
      } else {
        _selected.remove(id);
      }
    });
  }

  Future<void> _claim() async {
    final claimableIds = ref
            .read(myCompOffProvider)
            .asData
            ?.value
            .claimableEntries
            .map((e) => e.id)
            .toSet() ??
        const <String>{};
    final ids = _selected.where(claimableIds.contains).toList();
    if (ids.isEmpty) return;
    final ok = await ref.read(myCompOffProvider.notifier).claim(ids);
    if (ok && mounted) setState(() => _selected.clear());
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(myCompOffProvider);
    final canOpen = ref.watch(myCompOffMenuVisibleProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      drawer: const AppDrawer(),
      appBar: AppAppBar(
        title: 'My Comp-Off',
        showBack: false,
        actions: [
          IconButton(
            tooltip: 'Refresh eligible days',
            onPressed: async.isLoading
                ? null
                : () => ref.read(myCompOffProvider.notifier).syncEligible(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: !canOpen
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Leaves module not available for your account.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => RefreshIndicator(
                onRefresh: () => ref.read(myCompOffProvider.notifier).refresh(),
                child: ListView(
                  physics: _scrollPhysics,
                  padding: appScreenPadding,
                  children: [
                    AppHeroBanner(
                      icon: Icons.error_outline_rounded,
                      title: 'Unable to load Comp-Off',
                      message: e.toString().replaceAll('Exception: ', ''),
                    ),
                  ],
                ),
              ),
              data: (summary) => _buildBody(summary),
            ),
      bottomNavigationBar: () {
        final summary = async.asData?.value;
        if (summary == null || summary.disabledReason != null) {
          return null;
        }
        final selectedCount = _selected
            .where((id) => summary.claimableEntries.any((e) => e.id == id))
            .length;
        if (selectedCount == 0) return null;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton.icon(
              onPressed: _claim,
              icon: const Icon(Icons.send_rounded),
              label: Text('Claim selected ($selectedCount)'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
              ),
            ),
          ),
        );
      }(),
    );
  }

  Widget _buildBody(CompOffSummary summary) {
    final disabled = summary.disabledReason;
    final claimable = summary.claimableEntries;
    final claimableIds = claimable.map((e) => e.id).toSet();
    final selectedVisible =
        _selected.where(claimableIds.contains).toSet();

    return RefreshIndicator(
      onRefresh: () => ref.read(myCompOffProvider.notifier).syncEligible(),
      child: ListView(
        physics: _scrollPhysics,
        padding: appScreenPadding,
        children: [
          const AppHeroBanner(
            icon: Icons.beach_access_rounded,
            title: 'Compensatory Off',
            message:
                'Claim Comp-Off for work on weekoffs and holidays. Credited days appear as Compensatory Off leave.',
          ),
          const SizedBox(height: AppSpacing.md),
          if (disabled != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.softFill,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
              child: Text(
                disabled,
                style: TextStyle(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ),
          ] else ...[
            _summaryCards(summary, claimable),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                const Expanded(
                  child: AppSectionTitle('Worked weekoffs / holidays'),
                ),
                if (claimable.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        if (claimable
                            .every((e) => selectedVisible.contains(e.id))) {
                          _selected.clear();
                        } else {
                          _selected
                            ..clear()
                            ..addAll(claimable.map((e) => e.id));
                        }
                      });
                    },
                    child: Text(
                      claimable.every((e) => selectedVisible.contains(e.id))
                          ? 'Clear'
                          : 'Select all',
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (summary.entries.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    'No Comp-Off days yet.\nWork a weekoff or holiday, then refresh.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, height: 1.4),
                  ),
                ),
              )
            else
              ...summary.entries.map(
                (entry) => CompOffEntryTile(
                  entry: entry,
                  selected: selectedVisible.contains(entry.id),
                  onToggle: entry.claimable
                      ? (v) => _toggle(entry.id, v)
                      : null,
                ),
              ),
            const SizedBox(height: 80),
          ],
        ],
      ),
    );
  }

  Widget _summaryCards(CompOffSummary summary, List<CompOffEntry> claimable) {
    final eligibleCount =
        claimable.where((e) => e.status == 'eligible').length;
    final rejectedResubmit = claimable.length - eligibleCount;
    final bankProgress = summary.bankProgress;
    final towardNext = bankProgress.remainderMinutes;
    final stillNeeded = (bankProgress.minutesPerDay - towardNext)
        .clamp(0, bankProgress.minutesPerDay);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _statCard(
                label: 'Available balance',
                value: '${summary.leaveBalance} day(s)',
                hint: 'Use from Leave Apply as Compensatory Off',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                label: 'Mode',
                value: summary.isHourly ? 'Hourly' : 'Day-wise',
                hint: summary.isHourly
                    ? '${summary.hoursPerDay} hour(s) = 1 Comp-Off day'
                    : 'Each approved day credits 1 Comp-Off day',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (summary.isHourly)
          _statCard(
            label: 'Hour bank',
            value: formatCompOffMinutes(bankProgress.bankedMinutes),
            hint:
                '${formatCompOffMinutes(towardNext)} accumulated · '
                '${formatCompOffMinutes(stillNeeded)} more needed for the next Comp-Off day',
            fullWidth: true,
          )
        else
          _statCard(
            label: 'Claimable days',
            value: '${claimable.length}',
            hint: rejectedResubmit > 0
                ? 'Eligible $eligibleCount · Rejected $rejectedResubmit (can re-submit)'
                : 'Eligible $eligibleCount',
            fullWidth: true,
          ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => Navigator.pushNamed(context, '/leave-apply'),
            icon: const Icon(Icons.event_available_rounded, size: 18),
            label: const Text('Apply leave'),
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required String label,
    required String value,
    required String hint,
    bool fullWidth = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: fullWidth ? double.infinity : null,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: scheme.outline.withValues(alpha: 0.55)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hint,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.muted,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
