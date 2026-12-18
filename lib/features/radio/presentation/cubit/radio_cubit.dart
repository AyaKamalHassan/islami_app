import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/audio/radio_player.dart';
import '../../data/models/radio_station.dart';
import '../../data/models/reciter.dart';
import '../../data/radio_favorites.dart';
import '../../data/radio_repository.dart';
import 'radio_state.dart';

/// Cubit = the simple half of the state management: plain methods, no events.
/// It owns the station list, the reciter list, the open tab, the selection,
/// the live stream and the Firestore favourites.
class RadioCubit extends Cubit<RadioState> {
  /// [favorites] is `null` when Firebase is off or failed; the screen then
  /// shows no star and every favourite call below does nothing.
  /// [player] is `null` only in tests; the app always passes a real one.
  RadioCubit(
    this._repository, {
    RadioFavoritesStore? favorites,
    RadioPlayer? player,
  })  : _favorites = favorites,
        _player = player,
        super(RadioState(favoritesEnabled: favorites != null)) {
    _playerSubscription = player?.events.listen(_onPlayerEvent);
  }

  final RadioRepository _repository;
  final RadioFavoritesStore? _favorites;
  final RadioPlayer? _player;

  StreamSubscription<RadioPlayerEvent>? _playerSubscription;

  /// Shows whatever Hive has right away, then replaces it with the API answer
  /// and the Firestore favourites.
  Future<void> load() async {
    emit(
      state.copyWith(
        stations: _repository.readCachedStations() ?? const <RadioStation>[],
        reciters: _repository.readCachedReciters() ?? const <Reciter>[],
        selectedStationId: _repository.readSelectedStationId(),
        selectedReciterId: _repository.readSelectedReciterId(),
        tabIndex: _repository.readSelectedTabIndex(),
        isLoading: true,
        clearError: true,
      ),
    );

    final errors = <String>[];
    await Future.wait<void>([
      _loadStations(errors),
      _loadReciters(errors),
      _loadFavorites(),
    ]);

    emit(
      state.copyWith(
        isLoading: false,
        errorMessage: errors.isEmpty ? null : errors.join('\n'),
        clearError: errors.isEmpty,
      ),
    );
  }

  Future<void> refresh() => load();

  Future<void> selectTab(int index) async {
    if (index == state.tabIndex) return;
    emit(state.copyWith(tabIndex: index));
    await _repository.saveSelectedTabIndex(index);
  }

  /// Tapping a card marks it as the chosen one (remembered in Hive).
  Future<void> selectItemAt(int index) async {
    if (index < 0 || index >= state.itemCount) return;
    final id = state.idAt(index);

    if (state.isRecitersTab) {
      final isSame = state.selectedReciterId == id;
      emit(
        state.copyWith(
          selectedReciterId: isSame ? null : id,
          clearSelectedReciter: isSame,
        ),
      );
      await _repository.saveSelectedReciterId(isSame ? null : id);
      return;
    }

    final isSame = state.selectedStationId == id;
    emit(
      state.copyWith(
        selectedStationId: isSame ? null : id,
        clearSelectedStation: isSame,
      ),
    );
    await _repository.saveSelectedStationId(isSame ? null : id);
  }

  /// The play / pause button on a station card.
  ///
  /// Same station: pause when it is playing, resume when it is paused.
  /// Another station: open its stream and play it.
  Future<void> togglePlaybackAt(int index) async {
    if (state.isRecitersTab || index < 0 || index >= state.stations.length) return;

    final player = _player;
    if (player == null) return;

    final station = state.stations[index];
    if (station.url.trim().isEmpty) {
      emit(
        state.copyWith(
          playingStationId: station.id,
          playbackStatus: RadioPlaybackStatus.error,
          playbackError: 'This station has no stream address.',
        ),
      );
      return;
    }

    if (state.playingStationId == station.id) {
      switch (state.playbackStatus) {
        case RadioPlaybackStatus.playing:
          await _run(player.pause);
          return;
        case RadioPlaybackStatus.paused:
          emit(
            state.copyWith(
              playbackStatus: RadioPlaybackStatus.buffering,
              clearPlaybackError: true,
            ),
          );
          await _run(player.resume);
          return;
        case RadioPlaybackStatus.buffering:
          // Already opening this stream; a second tap would only restart it.
          return;
        case RadioPlaybackStatus.idle:
        case RadioPlaybackStatus.error:
          break;
      }
    }

    emit(
      state.copyWith(
        playingStationId: station.id,
        playbackStatus: RadioPlaybackStatus.buffering,
        clearPlaybackError: true,
      ),
    );
    await _run(() => player.play(station.url), stationId: station.id);
  }

  /// The stop button on the card that is playing.
  Future<void> stopPlayback() async {
    final player = _player;
    if (player == null) return;

    await _run(player.stop);
    emit(
      state.copyWith(
        playbackStatus: RadioPlaybackStatus.idle,
        clearPlayingStation: true,
        clearPlaybackError: true,
      ),
    );
  }

  /// The star on a station card. The change shows immediately, then goes to
  /// Firestore; if that write fails the star goes back and the error is
  /// rethrown so the screen can tell the user.
  Future<void> toggleFavorite(int stationId) async {
    final store = _favorites;
    if (store == null || !state.favoritesEnabled || stationId <= 0) return;

    final wasFavorite = state.favoriteStationIds.contains(stationId);
    emit(state.copyWith(favoriteStationIds: _withFavorite(stationId, !wasFavorite)));

    try {
      await store.setStationFavorite(stationId: stationId, isFavorite: !wasFavorite);
    } on Object catch (error) {
      emit(state.copyWith(favoriteStationIds: _withFavorite(stationId, wasFavorite)));
      debugPrint('[radio] could not save the favourite: $error');
      rethrow;
    }
  }

  /// A new set every time: the state must never hold a set that is edited
  /// in place, or the screen would not rebuild.
  Set<int> _withFavorite(int stationId, bool isFavorite) {
    final next = Set<int>.from(state.favoriteStationIds);
    if (isFavorite) {
      next.add(stationId);
    } else {
      next.remove(stationId);
    }
    return next;
  }

  void _onPlayerEvent(RadioPlayerEvent event) {
    if (isClosed) return;

    switch (event.state) {
      case RadioPlayerState.buffering:
        if (state.playingStationId == null) return;
        emit(state.copyWith(playbackStatus: RadioPlaybackStatus.buffering));
      case RadioPlayerState.playing:
        if (state.playingStationId == null) return;
        emit(
          state.copyWith(
            playbackStatus: RadioPlaybackStatus.playing,
            clearPlaybackError: true,
          ),
        );
      case RadioPlayerState.paused:
        if (state.playingStationId == null) return;
        emit(state.copyWith(playbackStatus: RadioPlaybackStatus.paused));
      case RadioPlayerState.completed:
        emit(
          state.copyWith(
            playbackStatus: RadioPlaybackStatus.idle,
            clearPlayingStation: true,
          ),
        );
      case RadioPlayerState.failed:
        emit(
          state.copyWith(
            playbackStatus: RadioPlaybackStatus.error,
            playbackError: event.message ?? 'The stream could not be played.',
          ),
        );
    }
  }

  /// Runs one player call and turns a thrown error into the error state.
  Future<void> _run(Future<void> Function() action, {int? stationId}) async {
    try {
      await action();
    } on Object catch (error) {
      debugPrint('[radio] playback failed: $error');
      if (isClosed) return;
      emit(
        state.copyWith(
          playingStationId: stationId,
          playbackStatus: RadioPlaybackStatus.error,
          playbackError: _describe(error),
        ),
      );
    }
  }

  String _describe(Object error) {
    final String text = error.toString();
    if (text.contains('SocketException') || text.contains('Connection')) {
      return 'No connection to the stream.';
    }
    return 'The stream could not be played.';
  }

  Future<void> _loadStations(List<String> errors) async {
    try {
      final stations = await _repository.fetchStations();
      emit(state.copyWith(stations: stations));
    } on Object catch (error) {
      if (state.stations.isEmpty) {
        errors.add('Radio stations: $error');
      }
    }
  }

  Future<void> _loadReciters(List<String> errors) async {
    try {
      final reciters = await _repository.fetchReciters();
      emit(state.copyWith(reciters: reciters));
    } on Object catch (error) {
      if (state.reciters.isEmpty) {
        errors.add('Reciters: $error');
      }
    }
  }

  /// Favourites are the cloud layer: if Firestore cannot be read (database
  /// not created yet, no rules, offline, ...) the star is hidden and the rest
  /// of the tab keeps working from Hive + the API.
  Future<void> _loadFavorites() async {
    final store = _favorites;
    if (store == null) return;

    try {
      final ids = await store.loadFavoriteStationIds();
      emit(state.copyWith(favoriteStationIds: ids, favoritesEnabled: true));
    } on Object catch (error) {
      debugPrint('[radio] favourites are off: $error');
      emit(state.copyWith(favoritesEnabled: false));
    }
  }

  @override
  Future<void> close() async {
    await _playerSubscription?.cancel();
    await _player?.dispose();
    return super.close();
  }
}
