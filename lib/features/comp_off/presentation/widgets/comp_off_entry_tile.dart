import 'package:flutter/material.dart';
import 'package:lms/core/theme/app_design.dart';
import 'package:lms/features/comp_off/data/models/comp_off_entry.dart';
import 'package:lms/features/comp_off/presentation/widgets/comp_off_status_chip.dart';

class CompOffEntryTile extends StatelessWidget {
  const CompOffEntryTile({
    super.key,
    required this.entry,
    this.selected = false,
    this.onToggle,
    this.showEmployee = false,
    this.trailing,
  });

  final CompOffEntry entry;
  final bool selected;
  final ValueChanged<bool>? onToggle;
  final bool showEmployee;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final canSelect = onToggle != null && entry.claimable;
    final employeeName = entry.user?.name?.trim();
    final payroll = entry.user?.detail.payrollCode?.trim();
    final dept = entry.user?.detail.departmentName?.trim();

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.md + 2),
        border: Border.all(
          color: selected
              ? scheme.primary.withValues(alpha: 0.55)
              : scheme.outline.withValues(alpha: 0.55),
        ),
        boxShadow: AppColors.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md + 2),
          onTap: canSelect ? () => onToggle!(!selected) : null,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (canSelect) ...[
                      Checkbox(
                        value: selected,
                        onChanged: (v) => onToggle!(v == true),
                        visualDensity: VisualDensity.compact,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (showEmployee &&
                              employeeName != null &&
                              employeeName.isNotEmpty) ...[
                            Text(
                              employeeName,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              [
                                if (payroll != null && payroll.isNotEmpty)
                                  payroll,
                                if (dept != null && dept.isNotEmpty) dept,
                              ].join(' · '),
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          Row(
                            children: [
                              Icon(
                                Icons.event_rounded,
                                size: 16,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                entry.workDate,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                              const Spacer(),
                              CompOffStatusChip(
                                status: entry.status,
                                label: showEmployee
                                    ? entry.managerStatusLabel
                                    : entry.statusLabel,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _metaChip(
                      context,
                      Icons.category_outlined,
                      entry.dayTypeLabel,
                    ),
                    _metaChip(
                      context,
                      Icons.schedule_rounded,
                      formatCompOffMinutes(entry.workedMinutes),
                    ),
                    _metaChip(
                      context,
                      Icons.replay_rounded,
                      'Attempt #${entry.attemptNumber}',
                    ),
                    if (entry.creditedDays > 0)
                      _metaChip(
                        context,
                        Icons.verified_outlined,
                        'Credited ${entry.creditedDays}',
                      ),
                  ],
                ),
                if (entry.remarks != null &&
                    entry.remarks!.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    entry.remarks!,
                    style: TextStyle(
                      color: entry.status == 'rejected'
                          ? AppColors.danger
                          : AppColors.muted,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                ],
                if (trailing != null) ...[
                  const SizedBox(height: 12),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _metaChip(BuildContext context, IconData icon, String label) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.softFill,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: scheme.outline.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: scheme.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
