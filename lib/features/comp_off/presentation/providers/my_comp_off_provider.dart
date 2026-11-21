import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lms/core/auth/auth_features.dart';
import 'package:lms/core/providers/global_loading_provider.dart';
import 'package:lms/core/providers/network_providers.dart';
import 'package:lms/features/auth/presentation/providers/auth_provider.dart';
import 'package:lms/features/comp_off/data/comp_off_api_service.dart';
import 'package:lms/features/comp_off/data/models/comp_off_summary.dart';

const leaveFeatureKey = 'leaves';
const leaveRequestReadPermission = 'leave.request.read';
const leaveRequestApprovePermission = 'leave.request.approve';

final compOffApiProvider = Provider<CompOffApiService>((ref) {
  return CompOffApiService(ref.read(apiServiceProvider));
});

bool canAccessMyCompOff({
  required List<String> permissions,
  required Map<String, dynamic> features,
  String? roleName,
  bool featuresLoaded = true,
}) {
  if (roleName == 'SuperAdmin') return true;
  if (!permissions.contains(leaveRequestReadPermission)) return false;
  if (!featuresLoaded) return true;
  return isFeatureEnabledForUser(
    features: features,
    feature: leaveFeatureKey,
    roleName: roleName,
  );
}

bool canAccessCompOffApprovals({
  required List<String> permissions,
  required Map<String, dynamic> features,
  String? roleName,
  bool featuresLoaded = true,
}) {
  if (roleName == 'SuperAdmin') return true;
  if (!permissions.contains(leaveRequestApprovePermission)) return false;
  if (!featuresLoaded) return true;
  return isFeatureEnabledForUser(
    features: features,
    feature: leaveFeatureKey,
    roleName: roleName,
  );
}

final myCompOffMenuVisibleProvider = Provider<bool>((ref) {
  final auth = ref.watch(authProvider);
  return canAccessMyCompOff(
    permissions: auth.permissions,
    features: auth.features,
    roleName: auth.roleName ?? auth.authUser?.role?.name,
    featuresLoaded: auth.featuresLoaded,
  );
});

final compOffApprovalsMenuVisibleProvider = Provider<bool>((ref) {
  final auth = ref.watch(authProvider);
  return canAccessCompOffApprovals(
    permissions: auth.permissions,
    features: auth.features,
    roleName: auth.roleName ?? auth.authUser?.role?.name,
    featuresLoaded: auth.featuresLoaded,
  );
});

final myCompOffProvider =
    AsyncNotifierProvider.autoDispose<MyCompOffNotifier, CompOffSummary>(
  MyCompOffNotifier.new,
);

class MyCompOffNotifier extends AsyncNotifier<CompOffSummary> {
  @override
  Future<CompOffSummary> build() {
    return ref.read(compOffApiProvider).getMy();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(compOffApiProvider).getMy());
  }

  Future<void> syncEligible() async {
    final loader = ref.read(globalLoadingProvider.notifier);
    try {
      loader.showLoading('Refreshing eligible days...');
      final summary = await ref.read(compOffApiProvider).syncMy();
      state = AsyncData(summary);
      loader.showSuccess('Eligible days refreshed from attendance');
    } catch (e) {
      loader.showError(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<bool> claim(List<String> entryIds, {String? remarks}) async {
    if (entryIds.isEmpty) return false;
    final loader = ref.read(globalLoadingProvider.notifier);
    try {
      loader.showLoading('Submitting Comp-Off claim...');
      await ref.read(compOffApiProvider).claim(entryIds, remarks: remarks);
      await refresh();
      loader.showSuccess('Comp-Off claim submitted for approval');
      return true;
    } catch (e) {
      loader.showError(e.toString().replaceAll('Exception: ', ''));
      return false;
    }
  }
}
