import '../../../core/services/local/prayer_times_cache.dart';
import 'models/prayer_times.dart';
import 'prayer_times_api.dart';

abstract class PrayerTimesRepository {
  Future<PrayerTimes> getPrayerTimes({
    required String city,
    required String country,
    required int method,
    bool forceRefresh = false,
  });
}

/// SQLite first, API second, and if the API cannot be reached the newest saved
/// row is returned instead of an error.
class PrayerTimesRepositoryImpl implements PrayerTimesRepository {
  PrayerTimesRepositoryImpl({required this.api, required this.cache});

  final PrayerTimesApi api;
  final PrayerTimesCache cache;

  @override
  Future<PrayerTimes> getPrayerTimes({
    required String city,
    required String country,
    required int method,
    bool forceRefresh = false,
  }) async {
    final today = _dayKey(DateTime.now());

    if (!forceRefresh) {
      final cached = await cache.read(
        day: today,
        city: city,
        country: country,
        method: method,
      );
      if (cached != null) {
        return PrayerTimes.fromCacheJson(cached);
      }
    }

    try {
      final times = await api.fetchToday(
        city: city,
        country: country,
        method: method,
      );
      await cache.save(
        day: today,
        city: city,
        country: country,
        method: method,
        payload: times.toCacheJson(),
      );
      return times;
    } on Object {
      final fallback = await cache.readLatest(
        city: city,
        country: country,
        method: method,
      );
      if (fallback != null) {
        return PrayerTimes.fromCacheJson(fallback);
      }
      rethrow;
    }
  }

  /// `2026-12-14`, used as the SQLite key for "today".
  String _dayKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
