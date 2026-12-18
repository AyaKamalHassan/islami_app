/// A 24h clock value split the way the prayer card shows it:
/// `04:04` + `AM`.
class Time12 {
  const Time12(this.hourMinute, this.period);

  final String hourMinute;
  final String period;

  @override
  String toString() => '$hourMinute $period';

  @override
  bool operator ==(Object other) =>
      other is Time12 && other.hourMinute == hourMinute && other.period == period;

  @override
  int get hashCode => Object.hash(hourMinute, period);
}

/// `'05:10'` -> `05:10 AM`, `'14:38'` -> `02:38 PM`.
/// A trailing timezone such as `'05:10 (EET)'` is ignored.
Time12 toTime12(String raw) {
  final cleaned = raw.trim().split(RegExp(r'\s+')).first;
  final parts = cleaned.split(':');
  if (parts.length < 2) return Time12(cleaned, '');

  final hour = int.tryParse(parts[0]);
  if (hour == null || hour < 0 || hour > 23) return Time12(cleaned, '');

  final minute = int.tryParse(parts[1]);
  final minuteLabel = (minute ?? 0).toString().padLeft(2, '0');
  final period = hour >= 12 ? 'PM' : 'AM';
  var hour12 = hour % 12;
  if (hour12 == 0) hour12 = 12;

  return Time12('${hour12.toString().padLeft(2, '0')}:$minuteLabel', period);
}

/// `'December'` -> `'Dec'`, `'Rajab'` -> `'Raj'`, `'Muharram'` -> `'Muh'`.
String monthAbbr(String monthName) {
  final trimmed = monthName.trim();
  if (trimmed.length <= 3) return trimmed;
  return trimmed.substring(0, 3);
}

/// Parses `'HH:mm'` into a time on [day]. Returns null when it cannot be read.
DateTime? timeOnDay(String raw, DateTime day) {
  final cleaned = raw.trim().split(RegExp(r'\s+')).first;
  final parts = cleaned.split(':');
  if (parts.length < 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  return DateTime(day.year, day.month, day.day, hour, minute);
}
