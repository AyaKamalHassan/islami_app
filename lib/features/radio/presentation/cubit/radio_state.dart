import 'package:equatable/equatable.dart';

import '../../data/models/radio_station.dart';
import '../../data/models/reciter.dart';

/// What the player is doing right now.
enum RadioPlaybackStatus { idle, buffering, playing, paused, error }

/// The radio screen has two tabs; 0 = Radio, 1 = Reciters (same as before).
class RadioState extends Equatable {
  const RadioState({
    this.tabIndex = 0,
    this.stations = const <RadioStation>[],
    this.reciters = const <Reciter>[],
    this.selectedStationId,
    this.selectedReciterId,
    this.favoriteStationIds = const <int>{},
    this.favoritesEnabled = false,
    this.playbackStatus = RadioPlaybackStatus.idle,
    this.playingStationId,
    this.playbackError,
    this.isLoading = false,
    this.errorMessage,
  });

  final int tabIndex;
  final List<RadioStation> stations;
  final List<Reciter> reciters;
  final int? selectedStationId;
  final int? selectedReciterId;

  /// The starred stations, as last read from / written to Firestore.
  final Set<int> favoriteStationIds;

  /// False while Firebase is off, still starting, or could not reach
  /// Firestore. The star is then not drawn at all.
  final bool favoritesEnabled;

  /// The live stream: idle, buffering, playing, paused or error.
  final RadioPlaybackStatus playbackStatus;

  /// The station the player is on (playing, paused, buffering or failed).
  final int? playingStationId;

  /// Shown on the card when [playbackStatus] is [RadioPlaybackStatus.error].
  final String? playbackError;

  final bool isLoading;
  final String? errorMessage;

  bool get isRecitersTab => tabIndex == 1;

  int get itemCount => isRecitersTab ? reciters.length : stations.length;

  String nameAt(int index) => isRecitersTab ? reciters[index].name : stations[index].name;

  int idAt(int index) => isRecitersTab ? reciters[index].id : stations[index].id;

  bool isSelectedAt(int index) =>
      isRecitersTab ? selectedReciterId == idAt(index) : selectedStationId == idAt(index);

  bool isFavoriteStation(int stationId) => favoriteStationIds.contains(stationId);

  /// The player is on this station, whatever it is doing.
  bool isActiveStation(int stationId) => playingStationId == stationId;

  bool isPlayingStation(int stationId) =>
      playingStationId == stationId && playbackStatus == RadioPlaybackStatus.playing;

  bool isBufferingStation(int stationId) =>
      playingStationId == stationId && playbackStatus == RadioPlaybackStatus.buffering;

  /// The error to show on this card, or null.
  String? playbackErrorFor(int stationId) =>
      playingStationId == stationId ? playbackError : null;

  /// True while the first screen is empty and something is still loading.
  bool get isFirstLoad => isLoading && itemCount == 0;

  RadioState copyWith({
    int? tabIndex,
    List<RadioStation>? stations,
    List<Reciter>? reciters,
    int? selectedStationId,
    int? selectedReciterId,
    bool clearSelectedStation = false,
    bool clearSelectedReciter = false,
    Set<int>? favoriteStationIds,
    bool? favoritesEnabled,
    RadioPlaybackStatus? playbackStatus,
    int? playingStationId,
    bool clearPlayingStation = false,
    String? playbackError,
    bool clearPlaybackError = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return RadioState(
      tabIndex: tabIndex ?? this.tabIndex,
      stations: stations ?? this.stations,
      reciters: reciters ?? this.reciters,
      selectedStationId:
          clearSelectedStation ? null : (selectedStationId ?? this.selectedStationId),
      selectedReciterId:
          clearSelectedReciter ? null : (selectedReciterId ?? this.selectedReciterId),
      favoriteStationIds: favoriteStationIds ?? this.favoriteStationIds,
      favoritesEnabled: favoritesEnabled ?? this.favoritesEnabled,
      playbackStatus: playbackStatus ?? this.playbackStatus,
      playingStationId: clearPlayingStation ? null : (playingStationId ?? this.playingStationId),
      playbackError: clearPlaybackError ? null : (playbackError ?? this.playbackError),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        tabIndex,
        stations,
        reciters,
        selectedStationId,
        selectedReciterId,
        favoriteStationIds,
        favoritesEnabled,
        playbackStatus,
        playingStationId,
        playbackError,
        isLoading,
        errorMessage,
      ];
}
