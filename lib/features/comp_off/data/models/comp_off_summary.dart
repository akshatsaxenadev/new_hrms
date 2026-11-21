import 'comp_off_entry.dart';

int _asInt(dynamic v, {int fallback = 0}) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse('$v') ?? fallback;
}

class CompOffBankProgress {
  final int bankedMinutes;
  final int minutesPerDay;
  final int daysReady;
  final int remainderMinutes;

  const CompOffBankProgress({
    required this.bankedMinutes,
    required this.minutesPerDay,
    required this.daysReady,
    required this.remainderMinutes,
  });

  factory CompOffBankProgress.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const CompOffBankProgress(
        bankedMinutes: 0,
        minutesPerDay: 480,
        daysReady: 0,
        remainderMinutes: 0,
      );
    }
    return CompOffBankProgress(
      bankedMinutes: _asInt(json['banked_minutes']),
      minutesPerDay: _asInt(json['minutes_per_day'], fallback: 480),
      daysReady: _asInt(json['days_ready']),
      remainderMinutes: _asInt(json['remainder_minutes']),
    );
  }
}

class CompOffSummary {
  final bool employeeEnabled;
  final bool companyEnabled;
  final String mode;
  final num hoursPerDay;
  final String? leaveTypeId;
  final num leaveBalance;
  final int bankedMinutes;
  final CompOffBankProgress bankProgress;
  final List<CompOffEntry> entries;

  const CompOffSummary({
    required this.employeeEnabled,
    required this.companyEnabled,
    required this.mode,
    required this.hoursPerDay,
    this.leaveTypeId,
    required this.leaveBalance,
    required this.bankedMinutes,
    required this.bankProgress,
    required this.entries,
  });

  bool get isHourly => mode.toLowerCase() == 'hourly';

  bool get isEnabled => companyEnabled && employeeEnabled;

  String? get disabledReason {
    if (!companyEnabled) {
      return 'Comp-Off is not enabled for your company.';
    }
    if (!employeeEnabled) {
      return 'Comp-Off is not enabled on your profile.';
    }
    return null;
  }

  List<CompOffEntry> get claimableEntries =>
      entries.where((e) => e.claimable).toList();

  factory CompOffSummary.fromJson(Map<String, dynamic> json) {
    final rawEntries = json['entries'];
    final entries = <CompOffEntry>[];
    if (rawEntries is List) {
      for (final e in rawEntries) {
        if (e is Map) {
          entries.add(CompOffEntry.fromJson(Map<String, dynamic>.from(e)));
        }
      }
    }

    final rawBank = json['bank_progress'];
    return CompOffSummary(
      employeeEnabled: json['employee_enabled'] == true,
      companyEnabled: json['company_enabled'] == true,
      mode: (json['mode'] ?? 'day_wise').toString(),
      hoursPerDay: json['hours_per_day'] is num
          ? json['hours_per_day'] as num
          : num.tryParse('${json['hours_per_day']}') ?? 8,
      leaveTypeId: json['leave_type_id']?.toString(),
      leaveBalance: json['leave_balance'] is num
          ? json['leave_balance'] as num
          : num.tryParse('${json['leave_balance']}') ?? 0,
      bankedMinutes: _asInt(json['banked_minutes']),
      bankProgress: CompOffBankProgress.fromJson(
        rawBank is Map ? Map<String, dynamic>.from(rawBank) : null,
      ),
      entries: entries,
    );
  }
}
