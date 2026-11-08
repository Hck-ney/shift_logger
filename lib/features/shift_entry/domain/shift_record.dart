import 'overtime_calculator.dart';

enum RecordStatus { draft, submitted }

class ShiftRecord {
  const ShiftRecord({
    required this.id,
    required this.date,
    required this.timeIn,
    required this.timeOut,
    required this.status,
    required this.updatedAt,
    this.breakHours = OvertimeCalculator.defaultBreakHours,
    this.managerId,
    this.managerName,
    this.supervisorId,
    this.supervisorName,
    this.shortAmount = 0,
    this.overAmount = 0,
    this.notes = '',
  });

  /// "yyyy-MM-dd" for a date. Used as the record id.
  static String keyFor(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  final String id;
  final DateTime date;
  final double timeIn;
  final double timeOut;
  final RecordStatus status;
  final DateTime updatedAt;
  final double breakHours;
  final String? managerId;
  final String? managerName;
  final String? supervisorId;
  final String? supervisorName;
  final double shortAmount;
  final double overAmount;
  final String notes;

  bool get isSubmitted => status == RecordStatus.submitted;

  OvertimeResult get overtime => OvertimeCalculator.calculate(
    timeIn: timeIn,
    timeOut: timeOut,
    breakHours: breakHours,
  );

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'timeIn': timeIn,
        'timeOut': timeOut,
        'status': status.name,
        'updatedAt': updatedAt.toIso8601String(),
        'breakHours': breakHours,
        'managerId': managerId,
        'managerName': managerName,
        'supervisorId': supervisorId,
        'supervisorName': supervisorName,
        'shortAmount': shortAmount,
        'overAmount': overAmount,
        'notes': notes,
      };

  factory ShiftRecord.fromJson(Map<String, dynamic> json) => ShiftRecord(
        id: json['id'] as String,
        date: DateTime.parse(json['date'] as String),
        timeIn: (json['timeIn'] as num).toDouble(),
        timeOut: (json['timeOut'] as num).toDouble(),
        status: RecordStatus.values.firstWhere(
          (s) => s.name == json['status'],
          orElse: () => RecordStatus.draft,
        ),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        breakHours: (json['breakHours'] as num?)?.toDouble() ??
        OvertimeCalculator.defaultBreakHours,
        managerId: json['managerId'] as String?,
        managerName: json['managerName'] as String?,
        supervisorId: json['supervisorId'] as String?,
        supervisorName: json['supervisorName'] as String?,
        shortAmount: (json['shortAmount'] as num?)?.toDouble() ?? 0,
        overAmount: (json['overAmount'] as num?)?.toDouble() ?? 0,
        notes: (json['notes'] as String?) ?? '',
      );
}
