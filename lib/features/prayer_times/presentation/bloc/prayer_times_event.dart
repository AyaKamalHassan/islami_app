import 'package:equatable/equatable.dart';

/// Bloc = the event/state half. The screen sends events, the bloc answers
/// with states.
abstract class PrayerTimesEvent extends Equatable {
  const PrayerTimesEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

/// Ask for the times. `forceRefresh` skips the SQLite copy.
class PrayerTimesRequested extends PrayerTimesEvent {
  const PrayerTimesRequested({this.forceRefresh = false});

  final bool forceRefresh;

  @override
  List<Object?> get props => <Object?>[forceRefresh];
}

/// Change the city shown (kept in the bloc, not saved yet).
class PrayerTimesCityChanged extends PrayerTimesEvent {
  const PrayerTimesCityChanged({required this.city, required this.country});

  final String city;
  final String country;

  @override
  List<Object?> get props => <Object?>[city, country];
}
