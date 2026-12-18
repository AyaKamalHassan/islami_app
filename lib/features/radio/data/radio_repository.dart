import 'dart:convert';

import 'models/radio_station.dart';
import 'models/reciter.dart';
import 'radio_api.dart';
import 'radio_local_cache.dart';

/// The radio tab reads through this, never from the API or Hive directly.
abstract class RadioRepository {
  /// Last saved lists, available instantly and without a connection.
  List<RadioStation>? readCachedStations();

  List<Reciter>? readCachedReciters();

  /// Fresh lists from the API; also refreshes the cache.
  Future<List<RadioStation>> fetchStations();

  Future<List<Reciter>> fetchReciters();

  int readSelectedTabIndex();

  Future<void> saveSelectedTabIndex(int index);

  int? readSelectedStationId();

  Future<void> saveSelectedStationId(int? id);

  int? readSelectedReciterId();

  Future<void> saveSelectedReciterId(int? id);
}

/// Offline-first: the Hive copy is shown immediately, the API answer replaces
/// it when it arrives.
class RadioRepositoryImpl implements RadioRepository {
  RadioRepositoryImpl({required this.api, required this.cache});

  final RadioApi api;
  final RadioLocalCache cache;

  @override
  List<RadioStation>? readCachedStations() {
    final raw = cache.readStationsJson();
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      return decoded
          .whereType<Map<Object?, Object?>>()
          .map((item) => RadioStation.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } on FormatException {
      return null;
    }
  }

  @override
  List<Reciter>? readCachedReciters() {
    final raw = cache.readRecitersJson();
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      return decoded
          .whereType<Map<Object?, Object?>>()
          .map((item) => Reciter.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } on FormatException {
      return null;
    }
  }

  @override
  Future<List<RadioStation>> fetchStations() async {
    final stations = await api.fetchStations();
    await cache.writeStationsJson(
      jsonEncode(stations.map((station) => station.toJson()).toList()),
    );
    return stations;
  }

  @override
  Future<List<Reciter>> fetchReciters() async {
    final reciters = await api.fetchReciters();
    await cache.writeRecitersJson(
      jsonEncode(reciters.map((reciter) => reciter.toJson()).toList()),
    );
    return reciters;
  }

  @override
  int readSelectedTabIndex() => cache.readSelectedTabIndex();

  @override
  Future<void> saveSelectedTabIndex(int index) => cache.writeSelectedTabIndex(index);

  @override
  int? readSelectedStationId() => cache.readSelectedStationId();

  @override
  Future<void> saveSelectedStationId(int? id) => cache.writeSelectedStationId(id);

  @override
  int? readSelectedReciterId() => cache.readSelectedReciterId();

  @override
  Future<void> saveSelectedReciterId(int? id) => cache.writeSelectedReciterId(id);
}
