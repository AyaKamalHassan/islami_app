import '../../../core/services/local/hive_service.dart';

/// Everything the radio tab remembers between launches.
abstract class RadioLocalCache {
  String? readStationsJson();

  Future<void> writeStationsJson(String json);

  String? readRecitersJson();

  Future<void> writeRecitersJson(String json);

  int readSelectedTabIndex();

  Future<void> writeSelectedTabIndex(int index);

  int? readSelectedStationId();

  Future<void> writeSelectedStationId(int? id);

  int? readSelectedReciterId();

  Future<void> writeSelectedReciterId(int? id);
}

/// Hive-backed implementation. Every call is a no-op when the boxes could not
/// be opened, so a storage problem never breaks the screen.
class HiveRadioCache implements RadioLocalCache {
  static const String _stationsKey = 'stations_json';
  static const String _recitersKey = 'reciters_json';
  static const String _tabKey = 'radio_selected_tab';
  static const String _stationIdKey = 'radio_selected_station_id';
  static const String _reciterIdKey = 'radio_selected_reciter_id';

  @override
  String? readStationsJson() => _readString(_stationsKey);

  @override
  Future<void> writeStationsJson(String json) => _write(_stationsKey, json);

  @override
  String? readRecitersJson() => _readString(_recitersKey);

  @override
  Future<void> writeRecitersJson(String json) => _write(_recitersKey, json);

  @override
  int readSelectedTabIndex() {
    final value = HiveService.settings?.get(_tabKey);
    return value is int && value >= 0 && value <= 1 ? value : 0;
  }

  @override
  Future<void> writeSelectedTabIndex(int index) => _write(_tabKey, index);

  @override
  int? readSelectedStationId() {
    final value = HiveService.settings?.get(_stationIdKey);
    return value is int ? value : null;
  }

  @override
  Future<void> writeSelectedStationId(int? id) => _write(_stationIdKey, id);

  @override
  int? readSelectedReciterId() {
    final value = HiveService.settings?.get(_reciterIdKey);
    return value is int ? value : null;
  }

  @override
  Future<void> writeSelectedReciterId(int? id) => _write(_reciterIdKey, id);

  String? _readString(String key) {
    final value = HiveService.radioCache?.get(key);
    return value is String && value.isNotEmpty ? value : null;
  }

  Future<void> _write(String key, Object? value) async {
    final box = HiveService.radioCache ?? HiveService.settings;
    if (box == null) return;
    if (value == null) {
      await box.delete(key);
    } else {
      await box.put(key, value);
    }
  }
}
