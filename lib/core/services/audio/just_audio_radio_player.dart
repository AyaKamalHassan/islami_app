import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'radio_player.dart';

/// [RadioPlayer] backed by the just_audio package.
///
/// just_audio reports the stream through two places: [AudioPlayer.playerState]
/// for buffering/playing/paused/completed, and `playbackEventStream` for the
/// errors that happen after the stream was opened. Both are folded into the
/// single [events] stream the cubit listens to.
class JustAudioRadioPlayer implements RadioPlayer {
  JustAudioRadioPlayer() {
    _stateSubscription = _player.playerStateStream.listen(_onPlayerState);
    _eventSubscription = _player.playbackEventStream.listen(
      (PlaybackEvent _) {},
      onError: (Object error, StackTrace stack) {
        debugPrint('[radio] playback error: $error');
        _emit(RadioPlayerEvent(RadioPlayerState.failed, message: _describe(error)));
      },
    );
  }

  final AudioPlayer _player = AudioPlayer();
  final StreamController<RadioPlayerEvent> _events =
      StreamController<RadioPlayerEvent>.broadcast();

  late final StreamSubscription<PlayerState> _stateSubscription;
  late final StreamSubscription<PlaybackEvent> _eventSubscription;

  @override
  Stream<RadioPlayerEvent> get events => _events.stream;

  @override
  Future<void> play(String url) async {
    _emit(const RadioPlayerEvent(RadioPlayerState.buffering));
    await _player.setUrl(url);
    // play() only completes when playback ends, so it is not awaited.
    unawaited(_player.play());
  }

  @override
  Future<void> resume() async {
    _emit(const RadioPlayerEvent(RadioPlayerState.buffering));
    unawaited(_player.play());
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() async {
    await _stateSubscription.cancel();
    await _eventSubscription.cancel();
    await _events.close();
    await _player.dispose();
  }

  void _onPlayerState(PlayerState value) {
    final RadioPlayerEvent? event;
    switch (value.processingState) {
      case ProcessingState.loading || ProcessingState.buffering:
        event = const RadioPlayerEvent(RadioPlayerState.buffering);
      case ProcessingState.completed:
        event = const RadioPlayerEvent(RadioPlayerState.completed);
      case ProcessingState.ready:
        event = RadioPlayerEvent(
          value.playing ? RadioPlayerState.playing : RadioPlayerState.paused,
        );
      case ProcessingState.idle:
        event = null;
    }
    if (event != null) _emit(event);
  }

  void _emit(RadioPlayerEvent event) {
    if (_events.isClosed) return;
    _events.add(event);
  }

  String _describe(Object error) {
    if (error is PlayerException) {
      final String? message = error.message;
      if (message != null && message.trim().isNotEmpty) return message;
    }
    return 'The stream could not be played.';
  }
}
