class DailyattendenceModel {
  final String date;
  final Summary summary;
  final List<Workers> workers;

  const DailyattendenceModel({
    required this.date,
    required this.summary,
    required this.workers,
  });

  factory DailyattendenceModel.fromJson(Map<String, dynamic> json) => DailyattendenceModel(
    date: json["date"]?.toString() ?? '',
    summary: json['summary'] != null && json['summary'] is Map<String, dynamic>
        ? Summary.fromJson(json['summary'] as Map<String, dynamic>)
        : const Summary(totalLabour: 0, present: 0, halfDay: 0, absent: 0, notMarked: 0),
    workers: (json['workers'] as List<dynamic>? ?? [])
        .map((e) => Workers.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  Map<String, dynamic> toJson() => {
    'date': date,
    'summary': summary,
    'workers': workers.map((e) => e.toJson()).toList(),
  };
}

class Workers {
  final int labourId;
  final String labourCode;
  final String name;
  final String mobile;
  final dynamic dailyRate;
  final bool isMarked;
  final dynamic status;
  final dynamic overtimeHours;
  final dynamic overtimeRate;
  final dynamic overtimeAmount;
  final dynamic dailyWage;
  final dynamic totalWage;
  final dynamic notes;
  final dynamic wageType;
  final dynamic perBrickRate;

  const Workers({
    required this.labourId,
    required this.labourCode,
    required this.name,
    required this.mobile,
    required this.dailyRate,
    required this.isMarked,
    required this.status,
    required this.overtimeHours,
    required this.overtimeRate,
    required this.overtimeAmount,
    required this.dailyWage,
    required this.totalWage,
    required this.notes,
    required this.wageType,
    required this.perBrickRate,
  });

  factory Workers.fromJson(Map<String, dynamic> json) => Workers(
    labourId: json['labour_id'] is num
        ? (json['labour_id'] as num).toInt()
        : (int.tryParse(json['labour_id']?.toString() ?? '0') ?? double.tryParse(json['labour_id']?.toString() ?? '0')?.toInt() ?? 0),
    labourCode: json['labour_code']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    mobile: json['mobile']?.toString() ?? '',
    dailyRate: json['daily_rate'],
    isMarked: json['is_marked'] ?? false,
    status: json['status'],
    overtimeHours: json['overtime_hours'],
    overtimeRate: json['overtime_rate'],
    overtimeAmount: json['overtime_amount'],
    dailyWage: json['daily_wage'],
    totalWage: json['total_wage'],
    notes: json['notes'],
    wageType: json['wage_type'] ?? json['wageType'] ?? json['type'],
    perBrickRate: json['per_brick_rate'] ?? json['perBrickRate'] ?? json['rate'],
  );

  Map<String, dynamic> toJson() => {
    'labour_id': labourId,
    'labour_code': labourCode,
    'name': name,
    'mobile': mobile,
    'daily_rate': dailyRate,
    'is_marked': isMarked,
    'status': status,
    'overtime_hours': overtimeHours,
    'overtime_rate': overtimeRate,
    'overtime_amount': overtimeAmount,
    'daily_wage': dailyWage,
    'total_wage': totalWage,
    'notes': notes,
    'wage_type': wageType,
    'per_brick_rate': perBrickRate,
  };
}

class Summary {
  final dynamic totalLabour;
  final dynamic present;
  final dynamic halfDay;
  final dynamic absent;
  final dynamic notMarked;

  const Summary({
    required this.totalLabour,
    required this.present,
    required this.halfDay,
    required this.absent,
    required this.notMarked,
  });

  factory Summary.fromJson(Map<String, dynamic> json) => Summary(
    totalLabour: json['total_labour'],
    present: json['present'],
    halfDay: json['half_day'],
    absent: json['absent'],
    notMarked: json['not_marked'],
  );
}
