/// What the audio player reports while a stream is running.
enum RadioPlayerState { buffering, playing, paused, completed, failed }

class RadioPlayerEvent {
  const RadioPlayerEvent(this.state, {this.message});

  final RadioPlayerState state;

  /// Why it failed, when [state] is [RadioPlayerState.failed].
  final String? message;
}

/// The radio tab talks to the player through this, so the cubit can be tested
/// without a platform audio channel.
abstract class RadioPlayer {
  /// Buffering / playing / paused / completed / failed, as they happen.
  Stream<RadioPlayerEvent> get events;

  /// Opens [url] and starts playing it.
  Future<void> play(String url);

  /// Continues the stream that is already open.
  Future<void> resume();

  Future<void> pause();

  Future<void> stop();

  Future<void> dispose();
}
