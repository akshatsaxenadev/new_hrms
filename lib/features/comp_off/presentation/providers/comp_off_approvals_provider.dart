import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lms/core/providers/global_loading_provider.dart';
import 'package:lms/features/comp_off/data/models/comp_off_entry.dart';
import 'package:lms/features/comp_off/presentation/providers/my_comp_off_provider.dart';

class CompOffApprovalsFilterNotifier extends Notifier<String> {
  @override
  String build() => 'all';

  void select(String filter) {
    if (state == filter) return;
    state = filter;
  }
}

final compOffApprovalsFilterProvider =
    NotifierProvider<CompOffApprovalsFilterNotifier, String>(
  CompOffApprovalsFilterNotifier.new,
);

class CompOffBusyIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? id) => state = id;
}

final compOffBusyIdProvider =
    NotifierProvider<CompOffBusyIdNotifier, String?>(CompOffBusyIdNotifier.new);

final compOffApprovalsProvider =
    AsyncNotifierProvider.autoDispose<
        CompOffApprovalsNotifier,
        List<CompOffEntry>>(CompOffApprovalsNotifier.new);

class CompOffApprovalsNotifier extends AsyncNotifier<List<CompOffEntry>> {
  @override
  Future<List<CompOffEntry>> build() {
    final filter = ref.watch(compOffApprovalsFilterProvider);
    return _load(filter);
  }

  Future<void> refresh() async {
    final filter = ref.read(compOffApprovalsFilterProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _load(filter));
  }

  /// Load all claims, then filter locally so `credited` maps to Approved
  /// (same as the chip label / counts).
  Future<List<CompOffEntry>> _load(String filter) async {
    final entries = await ref.read(compOffApiProvider).getClaims(status: 'all');
    if (filter == 'all') return entries;
    return entries.where((e) {
      final s = e.status.toLowerCase();
      switch (filter) {
        case 'pending':
          return s == 'pending';
        case 'rejected':
          return s == 'rejected';
        case 'approved':
          return s == 'approved' || s == 'credited';
        default:
          return true;
      }
    }).toList();
  }

  Future<bool> approve(String id) async {
    final loader = ref.read(globalLoadingProvider.notifier);
    ref.read(compOffBusyIdProvider.notifier).set(id);
    try {
      loader.showLoading('Approving Comp-Off...');
      await ref.read(compOffApiProvider).updateStatus(
            id,
            status: 'approved',
          );
      await refresh();
      loader.showSuccess('Comp-Off approved and credited');
      return true;
    } catch (e) {
      loader.showError(e.toString().replaceAll('Exception: ', ''));
      return false;
    } finally {
      ref.read(compOffBusyIdProvider.notifier).set(null);
    }
  }

  Future<bool> reject(String id, String remarks) async {
    final reason = remarks.trim();
    if (reason.isEmpty) {
      ref.read(globalLoadingProvider.notifier).showError(
            'Rejection reason is mandatory',
          );
      return false;
    }
    final loader = ref.read(globalLoadingProvider.notifier);
    ref.read(compOffBusyIdProvider.notifier).set(id);
    try {
      loader.showLoading('Rejecting Comp-Off...');
      await ref.read(compOffApiProvider).updateStatus(
            id,
            status: 'rejected',
            remarks: reason,
          );
      await refresh();
      loader.showSuccess('Comp-Off rejected');
      return true;
    } catch (e) {
      loader.showError(e.toString().replaceAll('Exception: ', ''));
      return false;
    } finally {
      ref.read(compOffBusyIdProvider.notifier).set(null);
    }
  }
}
