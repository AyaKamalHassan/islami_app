import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/services/device/device_id_store.dart';
import '../../../core/services/firebase/firebase_bootstrap.dart';
import '../../../core/services/local/hive_service.dart';

/// The cloud copy of the favourite radio stations.
///
/// This is the only place in the app that talks to Firestore, so the radio
/// cubit can be tested without a Firebase project.
abstract class RadioFavoritesStore {
  /// The station ids this install has starred.
  Future<Set<int>> loadFavoriteStationIds();

  /// Adds or removes one station id in the cloud.
  Future<void> setStationFavorite({
    required int stationId,
    required bool isFavorite,
  });
}

/// One document per install:
/// `radio_favorites/<deviceId>` → `{deviceId, stationIds: [1, 4, 9], updatedAt}`.
///
/// `stationIds` is a plain array, so a star tap is a single atomic
/// arrayUnion/arrayRemove and two taps in a row cannot lose one of them.
class FirestoreRadioFavoritesStore implements RadioFavoritesStore {
  FirestoreRadioFavoritesStore({
    required this.deviceId,
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Collection name. Create it in the Firebase console (or let the first
  /// write create it) and add the rules from WHAT_CHANGED.md.
  static const String collectionName = 'radio_favorites';

  /// A Firestore call that hangs must not freeze the radio tab.
  static const Duration callTimeout = Duration(seconds: 10);

  final String deviceId;
  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> get _document =>
      _firestore.collection(collectionName).doc(deviceId);

  @override
  Future<Set<int>> loadFavoriteStationIds() async {
    final snapshot = await _document.get().timeout(callTimeout);
    return parseStationIds(snapshot.data()?['stationIds']);
  }

  @override
  Future<void> setStationFavorite({
    required int stationId,
    required bool isFavorite,
  }) async {
    await _document
        .set(<String, Object?>{
          'deviceId': deviceId,
          'stationIds': isFavorite
              ? FieldValue.arrayUnion(<int>[stationId])
              : FieldValue.arrayRemove(<int>[stationId]),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true))
        .timeout(callTimeout);
  }

  /// Firestore gives the array back as `List<dynamic>` with numbers in it;
  /// anything that is not a positive id is dropped.
  static Set<int> parseStationIds(Object? raw) {
    if (raw is! List) return <int>{};
    return raw
        .whereType<num>()
        .map((value) => value.toInt())
        .where((id) => id > 0)
        .toSet();
  }
}

/// The store to use on this launch, or `null` when Firebase is off or failed.
///
/// `null` means the radio screen shows no star at all and behaves exactly as
/// it did before Firestore was added.
Future<RadioFavoritesStore?> createRadioFavoritesStore() async {
  if (!FirebaseBootstrap.isReady) return null;

  try {
    final deviceId = await DeviceIdStore(HiveService.settings).readOrCreate();
    return FirestoreRadioFavoritesStore(deviceId: deviceId);
  } on Object catch (error) {
    debugPrint('[radio] favourites are off: $error');
    return null;
  }
}
