/// Formats a decimal hour (e.g. 17.5) as "5:30 PM".
String formatClock(double hours) {
  final h24 = hours.floor();
  final minutes = ((hours - h24) * 60).round();
  final period = h24 >= 12 ? 'PM' : 'AM';
  var h12 = h24 % 12;
  if (h12 == 0) h12 = 12;
  return '$h12:${minutes.toString().padLeft(2, '0')} $period';
}

/// Formats a decimal duration (e.g. 1.5) as "1:30 hr".
String formatHoursMinutes(double hours) {
  final whole = hours.floor();
  final minutes = ((hours - whole) * 60).round();
  return '$whole:${minutes.toString().padLeft(2, '0')} hr';
}

/// Formats a date as "Wednesday, Oct 24".
String formatShiftDate(DateTime date) {
  const weekdays = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
  ];
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
}

// THIS IS FOR COPY-TO-CLIPBOARD FEAT

String formatTime(double hours) {
  final h24 = hours.floor();
  final minutes = ((hours - h24) * 60).round();
  var h12 = h24 % 12;
  if (h12 == 0) h12 = 12;
  return '$h12:${minutes.toString().padLeft(2, '0')}';
}

