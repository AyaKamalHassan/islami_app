import 'package:equatable/equatable.dart';

import '../../data/models/prayer_times.dart';

abstract class PrayerTimesState extends Equatable {
  const PrayerTimesState();

  @override
  List<Object?> get props => const <Object?>[];
}

class PrayerTimesInitial extends PrayerTimesState {
  const PrayerTimesInitial();
}

class PrayerTimesLoading extends PrayerTimesState {
  const PrayerTimesLoading();
}

class PrayerTimesSuccess extends PrayerTimesState {
  const PrayerTimesSuccess({required this.times, this.warning});

  final PrayerTimes times;

  /// Set when the shown times came from the local copy instead of the API.
  final String? warning;

  @override
  List<Object?> get props => <Object?>[times, warning];
}

class PrayerTimesFailure extends PrayerTimesState {
  const PrayerTimesFailure({required this.message});

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}
