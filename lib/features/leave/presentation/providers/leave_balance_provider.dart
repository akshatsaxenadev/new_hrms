import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lms/features/leave/data/leave_type_api_service.dart';

import '../../../../core/providers/network_providers.dart';
import '../../data/leave_balance_api_service.dart';
import '../../data/models/leave_balance_model.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

final leaveBalanceApiProvider = Provider<LeaveBalanceApiService>((ref) {
  final api = ref.read(apiServiceProvider);
  return LeaveBalanceApiService(api);
});

final leaveTypeApiProvider = Provider<LeaveTypeApiService>((ref) {
  final api = ref.read(apiServiceProvider);
  return LeaveTypeApiService(api);
});

final leaveBalanceProvider =
    AsyncNotifierProvider.autoDispose<LeaveBalanceNotifier, List<LeaveBalance>>(
      LeaveBalanceNotifier.new,
    );

class LeaveBalanceNotifier extends AsyncNotifier<List<LeaveBalance>> {
  @override
  Future<List<LeaveBalance>> build() async {
    // 👇 react to auth changes
    ref.listen(authProvider, (previous, next) {
      if (next.isSubscriptionExpired) {
        ref.invalidateSelf();
      }
    });

    final auth = ref.watch(authProvider);
    if (auth.profile == null) {
      throw Exception("USER_NOT_READY");
    }

    final balanceApi = ref.read(leaveBalanceApiProvider);
    final typeApi = ref.read(leaveTypeApiProvider);

    final balances = await balanceApi.fetchLeaveBalance();
    final types = await typeApi.fetchLeaveTypes();

    // 👇 check again after API calls
    final latestAuth = ref.read(authProvider);
    if (latestAuth.isSubscriptionExpired) {
      return [];
    }

    final Map<String, dynamic> typeMap = {
      for (var t in types)
        if (t is Map && t['id'] != null) t['id'].toString(): Map<String, dynamic>.from(t),
    };

    return balances.map<LeaveBalance>((balance) {
      final rawTypeId = balance is Map ? balance['leave_type_id'] : null;
      final leaveType = rawTypeId == null ? null : typeMap[rawTypeId.toString()];
      return LeaveBalance.fromJson(
        Map<String, dynamic>.from(balance as Map),
        leaveType,
      );
    }).toList();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = AsyncData(await build());
  }
}
