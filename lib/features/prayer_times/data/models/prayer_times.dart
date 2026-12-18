import '../../../../core/utils/time_format.dart';

/// One row of the prayer card.
class PrayerSlot {
  const PrayerSlot({
    required this.key,
    required this.label,
    required this.time,
    required this.period,
  });

  /// API key: Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha.
  final String key;

  /// What the card prints.
  final String label;

  /// 12h clock, e.g. `04:04`.
  final String time;

  /// `AM` or `PM`.
  final String period;
}

/// The next prayer and how long is left until it.
class NextPrayer {
  const NextPrayer({required this.key, required this.at, required this.remaining});

  final String key;
  final DateTime at;

  /// `HH:mm` until [at].
  final String remaining;
}

/// Everything the prayer-times card shows, plus the raw 24h timings.
class PrayerTimes {
  const PrayerTimes({
    required this.city,
    required this.country,
    required this.gregorianDay,
    required this.gregorianMonth,
    required this.gregorianYear,
    required this.hijriDay,
    required this.hijriMonth,
    required this.hijriYear,
    required this.weekday,
    required this.timings,
    required this.fetchedAt,
    this.fromCache = false,
  });

  /// The five rows the original card shows, in the original order and with
  /// the original labels (`ASR` is spelled that way on purpose).
  static const List<List<String>> displayOrder = <List<String>>[
    <String>['Sunrise', 'Sunrise'],
    <String>['Dhuhr', 'Dhuhr'],
    <String>['Asr', 'ASR'],
    <String>['Maghrib', 'Maghrib'],
    <String>['Isha', 'Isha'],
  ];

  /// Prayers only, used to work out which one is next.
  static const List<String> prayerOrder = <String>[
    'Fajr',
    'Dhuhr',
    'Asr',
    'Maghrib',
    'Isha',
  ];

  final String city;
  final String country;
  final String gregorianDay;
  final String gregorianMonth;
  final String gregorianYear;
  final String hijriDay;
  final String hijriMonth;
  final String hijriYear;
  final String weekday;

  /// Raw 24h timings exactly as the API sent them, e.g. `{'Fajr': '05:10'}`.
  final Map<String, String> timings;
  final DateTime fetchedAt;
  final bool fromCache;

  /// `14 Dec,\n2026`, matching the original card.
  String get gregorianLabel =>
      '$gregorianDay ${monthAbbr(gregorianMonth)},\n$gregorianYear';

  /// `05 Raj,\n1448`, matching the original card.
  String get hijriLabel =>
      '${hijriDay.padLeft(2, '0')} ${monthAbbr(hijriMonth)},\n$hijriYear';

  List<PrayerSlot> get slots {
    final result = <PrayerSlot>[];
    for (final row in displayOrder) {
      final raw = timings[row[0]];
      if (raw == null || raw.isEmpty) continue;
      final time = toTime12(raw);
      result.add(
        PrayerSlot(key: row[0], label: row[1], time: time.hourMinute, period: time.period),
      );
    }
    return result;
  }

  /// The next prayer after [now]; after Isha it is tomorrow's Fajr.
  NextPrayer? nextPrayer(DateTime now) {
    for (final key in prayerOrder) {
      final at = _timeOf(key, now);
      if (at == null) continue;
      if (at.isAfter(now)) return _next(key, at, now);
    }
    final fajrTomorrow = _timeOf('Fajr', now.add(const Duration(days: 1)));
    if (fajrTomorrow == null) return null;
    return _next('Fajr', fajrTomorrow, now);
  }

  NextPrayer _next(String key, DateTime at, DateTime now) {
    final left = at.difference(now);
    final hours = left.inHours.toString().padLeft(2, '0');
    final minutes = left.inMinutes.remainder(60).abs().toString().padLeft(2, '0');
    return NextPrayer(key: key, at: at, remaining: '$hours:$minutes');
  }

  DateTime? _timeOf(String key, DateTime day) {
    final raw = timings[key];
    if (raw == null || raw.isEmpty) return null;
    return timeOnDay(raw, day);
  }

  Map<String, dynamic> toCacheJson() => <String, dynamic>{
        'city': city,
        'country': country,
        'gregorian_day': gregorianDay,
        'gregorian_month': gregorianMonth,
        'gregorian_year': gregorianYear,
        'hijri_day': hijriDay,
        'hijri_month': hijriMonth,
        'hijri_year': hijriYear,
        'weekday': weekday,
        'timings': timings,
        'fetched_at': fetchedAt.toIso8601String(),
      };

  factory PrayerTimes.fromCacheJson(Map<String, dynamic> json) {
    final rawTimings = json['timings'];
    return PrayerTimes(
      city: (json['city'] ?? '').toString(),
      country: (json['country'] ?? '').toString(),
      gregorianDay: (json['gregorian_day'] ?? '').toString(),
      gregorianMonth: (json['gregorian_month'] ?? '').toString(),
      gregorianYear: (json['gregorian_year'] ?? '').toString(),
      hijriDay: (json['hijri_day'] ?? '').toString(),
      hijriMonth: (json['hijri_month'] ?? '').toString(),
      hijriYear: (json['hijri_year'] ?? '').toString(),
      weekday: (json['weekday'] ?? '').toString(),
      timings: rawTimings is Map
          ? rawTimings.map((key, value) => MapEntry(key.toString(), value.toString()))
          : const <String, String>{},
      fetchedAt: DateTime.tryParse((json['fetched_at'] ?? '').toString()) ?? DateTime.now(),
      fromCache: true,
    );
  }

  /// Reads the aladhan `timingsByCity` answer.
  factory PrayerTimes.fromApiJson(
    Map<String, dynamic> json, {
    required String city,
    required String country,
    required DateTime fetchedAt,
  }) {
    final data = json['data'];
    if (data is! Map) {
      throw const FormatException('The prayer times answer has no data.');
    }

    final date = data['date'] is Map ? data['date'] as Map : const <Object?, Object?>{};
    final gregorian =
        date['gregorian'] is Map ? date['gregorian'] as Map : const <Object?, Object?>{};
    final hijri = date['hijri'] is Map ? date['hijri'] as Map : const <Object?, Object?>{};

    final rawTimings = data['timings'];
    final timings = <String, String>{};
    if (rawTimings is Map) {
      rawTimings.forEach((key, value) {
        timings[key.toString()] = value.toString();
      });
    }
    if (timings.isEmpty) {
      throw const FormatException('The prayer times answer has no timings.');
    }

    String pick(Map<Object?, Object?> source, String key) {
      final value = source[key];
      return value == null ? '' : value.toString();
    }

    final gregorianMonth = gregorian['month'] is Map ? gregorian['month'] as Map : const <Object?, Object?>{};
    final gregorianWeekday =
        gregorian['weekday'] is Map ? gregorian['weekday'] as Map : const <Object?, Object?>{};
    final hijriMonth = hijri['month'] is Map ? hijri['month'] as Map : const <Object?, Object?>{};

    return PrayerTimes(
      city: city,
      country: country,
      gregorianDay: pick(gregorian, 'day'),
      gregorianMonth: pick(gregorianMonth, 'en'),
      gregorianYear: pick(gregorian, 'year'),
      hijriDay: pick(hijri, 'day'),
      hijriMonth: pick(hijriMonth, 'en'),
      hijriYear: pick(hijri, 'year'),
      weekday: pick(gregorianWeekday, 'en'),
      timings: timings,
      fetchedAt: fetchedAt,
    );
  }
}
