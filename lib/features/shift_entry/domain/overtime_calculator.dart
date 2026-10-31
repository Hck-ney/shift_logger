class OvertimeResult {
  const OvertimeResult({
    required this.totalHours,
    required this.overtimeHours,
    required this.baselineHours,
  });

  final double totalHours;
  final double overtimeHours;
  final double baselineHours;

  bool get hasOvertime => overtimeHours > 0;
}

abstract final class OvertimeCalculator {
  static const double defaultBaseline = 10.0;
  static const double overtimeRate = 1.5;

  static OvertimeResult calculate({
    required double timeIn,
    required double timeOut,
    double baseline = defaultBaseline,
  }) {
    final total = (timeOut - timeIn).clamp(0.0, double.infinity).toDouble();
    final ot = (total - baseline).clamp(0.0, double.infinity).toDouble();
    return OvertimeResult(
      totalHours: total,
      overtimeHours: ot,
      baselineHours: baseline,
    );
  }
}
