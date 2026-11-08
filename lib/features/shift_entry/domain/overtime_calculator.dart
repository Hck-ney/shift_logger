class OvertimeResult {
  const OvertimeResult({
    required this.totalHours,
    required this.breakHours,
    required this.workedHours,
    required this.overtimeHours,
    required this.baselineHours,
  });

  final double totalHours;
  final double breakHours;
  final double workedHours;
  final double overtimeHours;
  final double baselineHours;

  bool get hasOvertime => overtimeHours > 0;
}

abstract final class OvertimeCalculator {
  static const double standardWorkHours = 8.0;
  static const double defaultBreakHours = 2.0;
  static const double overtimeRate = 1.5;

  static OvertimeResult calculate({
    required double timeIn,
    required double timeOut,
    double breakHours = defaultBreakHours,
  }) {
    final total = (timeOut - timeIn).clamp(0.0, double.infinity).toDouble();
    final worked = (total - breakHours).clamp(0.0, double.infinity).toDouble();
    final ot = (worked - standardWorkHours).clamp(0.0, double.infinity).toDouble();
    return OvertimeResult(
      totalHours: total,
      breakHours: breakHours,
      workedHours: worked,
      overtimeHours: ot,
      baselineHours: standardWorkHours + breakHours,
    );
  }
}