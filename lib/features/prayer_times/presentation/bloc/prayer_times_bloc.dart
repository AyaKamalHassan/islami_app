import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_backend_config.dart';
import '../../data/models/prayer_times.dart';
import '../../data/prayer_times_repository.dart';
import 'prayer_times_event.dart';
import 'prayer_times_state.dart';

class PrayerTimesBloc extends Bloc<PrayerTimesEvent, PrayerTimesState> {
  PrayerTimesBloc({
    required this.repository,
    String initialCity = AppBackendConfig.defaultCity,
    String initialCountry = AppBackendConfig.defaultCountry,
    int initialMethod = AppBackendConfig.prayerCalculationMethod,
  })  : _city = initialCity,
        _country = initialCountry,
        _method = initialMethod,
        super(const PrayerTimesInitial()) {
    on<PrayerTimesRequested>(_onRequested);
    on<PrayerTimesCityChanged>(_onCityChanged);
  }

  final PrayerTimesRepository repository;
  String _city;
  String _country;
  final int _method;

  /// Kept so a failed refresh can still show something instead of an empty card.
  PrayerTimes? _lastTimes;

  String get city => _city;

  String get country => _country;

  Future<void> _onRequested(
    PrayerTimesRequested event,
    Emitter<PrayerTimesState> emit,
  ) async {
    if (_lastTimes == null) {
      emit(const PrayerTimesLoading());
    }

    try {
      final times = await repository.getPrayerTimes(
        city: _city,
        country: _country,
        method: _method,
        forceRefresh: event.forceRefresh,
      );
      _lastTimes = times;
      emit(
        PrayerTimesSuccess(
          times: times,
          warning: times.fromCache ? 'Offline copy: last saved times.' : null,
        ),
      );
    } on Object catch (error) {
      final lastTimes = _lastTimes;
      if (lastTimes != null) {
        emit(
          PrayerTimesSuccess(
            times: lastTimes,
            warning: 'Could not refresh: $error',
          ),
        );
      } else {
        emit(PrayerTimesFailure(message: error.toString()));
      }
    }
  }

  Future<void> _onCityChanged(
    PrayerTimesCityChanged event,
    Emitter<PrayerTimesState> emit,
  ) async {
    _city = event.city;
    _country = event.country;
    _lastTimes = null;
    add(const PrayerTimesRequested());
  }
}
