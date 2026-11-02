import '../../../core/utils/time_formatters.dart';

/// "Wednesday, Oct 24, 2026"
String historyDateLabel(DateTime d) => '${formatShiftDate(d)}, ${d.year}';
