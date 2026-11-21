class CompOffUserDetail {
  final String? payrollCode;
  final String? designation;
  final String? departmentName;

  const CompOffUserDetail({
    this.payrollCode,
    this.designation,
    this.departmentName,
  });

  factory CompOffUserDetail.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const CompOffUserDetail();
    return CompOffUserDetail(
      payrollCode: json['payroll_code']?.toString(),
      designation: json['designation']?.toString(),
      departmentName: json['department_name']?.toString(),
    );
  }
}

class CompOffUser {
  final String? id;
  final String? name;
  final String? email;
  final CompOffUserDetail detail;

  const CompOffUser({
    this.id,
    this.name,
    this.email,
    this.detail = const CompOffUserDetail(),
  });

  factory CompOffUser.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const CompOffUser();
    final rawDetail = json['employee_detail'];
    return CompOffUser(
      id: json['id']?.toString(),
      name: json['name']?.toString(),
      email: json['email']?.toString(),
      detail: CompOffUserDetail.fromJson(
        rawDetail is Map ? Map<String, dynamic>.from(rawDetail) : null,
      ),
    );
  }
}

class CompOffEntry {
  final String id;
  final String workDate;
  final String dayType;
  final int workedMinutes;
  final int attemptNumber;
  final String status;
  final num creditedDays;
  final String? remarks;
  final bool claimable;
  final bool isLatestAttempt;
  final CompOffUser? user;

  const CompOffEntry({
    required this.id,
    required this.workDate,
    required this.dayType,
    required this.workedMinutes,
    required this.attemptNumber,
    required this.status,
    required this.creditedDays,
    this.remarks,
    required this.claimable,
    required this.isLatestAttempt,
    this.user,
  });

  factory CompOffEntry.fromJson(Map<String, dynamic> json) {
    final status = (json['status'] ?? '').toString().toLowerCase();
    final isLatest = json['is_latest_attempt'] != false;
    final claimableFlag = json['claimable'] == true;
    final canClaim = claimableFlag ||
        (isLatest && (status == 'eligible' || status == 'rejected'));

    final rawUser = json['user'];
    return CompOffEntry(
      id: json['id']?.toString() ?? '',
      workDate: json['work_date']?.toString() ?? '',
      dayType: json['day_type']?.toString() ?? '',
      workedMinutes: _asInt(json['worked_minutes']),
      attemptNumber: _asInt(json['attempt_number'], fallback: 1),
      status: status,
      creditedDays: json['credited_days'] is num
          ? json['credited_days'] as num
          : num.tryParse('${json['credited_days']}') ?? 0,
      remarks: json['remarks']?.toString(),
      claimable: canClaim,
      isLatestAttempt: isLatest,
      user: rawUser is Map
          ? CompOffUser.fromJson(Map<String, dynamic>.from(rawUser))
          : null,
    );
  }

  String get dayTypeLabel {
    final t = dayType.toLowerCase();
    if (t == 'week_off' || t == 'weekoff') return 'Week off';
    if (t == 'holiday') return 'Holiday';
    return dayType.replaceAll('_', ' ');
  }

  String get statusLabel {
    switch (status) {
      case 'eligible':
        return 'Eligible';
      case 'pending':
        return 'Pending approval';
      case 'rejected':
        return 'Rejected';
      case 'credited':
        return 'Credited';
      case 'approved':
        return 'Approved';
      default:
        return status.isEmpty ? '—' : status;
    }
  }

  String get managerStatusLabel {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'rejected':
        return 'Rejected';
      case 'credited':
      case 'approved':
        return 'Approved';
      default:
        return status.isEmpty ? '—' : status;
    }
  }

  static int _asInt(dynamic v, {int fallback = 0}) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('$v') ?? fallback;
  }
}

String formatCompOffMinutes(int mins) {
  final m = mins < 0 ? 0 : mins;
  final h = m ~/ 60;
  final r = m % 60;
  if (h <= 0) return '${r}m';
  return r == 0 ? '${h}h' : '${h}h ${r}m';
}
