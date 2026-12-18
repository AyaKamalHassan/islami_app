import '../../../core/config/app_backend_config.dart';
import '../../../core/services/remote/api_client.dart';
import 'models/prayer_times.dart';

/// aladhan.com `timingsByCity`: free, no key, no sign-up.
class PrayerTimesApi {
  PrayerTimesApi(this._client);

  final ApiClient _client;

  Future<PrayerTimes> fetchToday({
    required String city,
    required String country,
    required int method,
  }) async {
    final url = Uri.parse(
      '${AppBackendConfig.prayerTimesApiBaseUrl}/timingsByCity',
    ).replace(
      queryParameters: <String, String>{
        'city': city,
        'country': country,
        'method': '$method',
      },
    ).toString();

    final json = await _client.getJson(url);
    return PrayerTimes.fromApiJson(
      json,
      city: city,
      country: country,
      fetchedAt: DateTime.now(),
    );
  }
}
