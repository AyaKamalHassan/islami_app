import '../../../core/config/app_backend_config.dart';
import '../../../core/services/remote/api_client.dart';
import 'models/radio_station.dart';
import 'models/reciter.dart';

/// The two mp3quran endpoints the radio tab needs.
/// Both are public and need no key.
class RadioApi {
  RadioApi(this._client);

  final ApiClient _client;

  Future<List<RadioStation>> fetchStations() async {
    final json = await _client.getJson(
      '${AppBackendConfig.radioApiBaseUrl}/radios?language=ar',
    );
    return _mapList(
      json['radios'],
      RadioStation.fromJson,
      (station) => station.name,
    );
  }

  Future<List<Reciter>> fetchReciters() async {
    final json = await _client.getJson(
      '${AppBackendConfig.radioApiBaseUrl}/reciters?language=ar',
    );
    return _mapList(
      json['reciters'],
      Reciter.fromJson,
      (reciter) => reciter.name,
    );
  }

  List<T> _mapList<T>(
    Object? raw,
    T Function(Map<String, dynamic>) build,
    String Function(T) nameOf,
  ) {
    if (raw is! List) {
      throw const ApiException('The list is missing from the answer.');
    }
    return raw
        .whereType<Map<Object?, Object?>>()
        .map((item) => build(Map<String, dynamic>.from(item)))
        .where((item) => nameOf(item).trim().isNotEmpty)
        .toList();
  }
}
