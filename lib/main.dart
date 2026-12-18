import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/services/audio/just_audio_radio_player.dart';
import 'core/services/firebase/firebase_bootstrap.dart';
import 'core/services/local/hive_service.dart';
import 'core/services/local/prayer_times_cache.dart';
import 'core/services/remote/api_client.dart';
import 'core/services/supabase/supabase_bootstrap.dart';
import 'core/theme/app_theme.dart';
import 'features/prayer_times/data/prayer_times_api.dart';
import 'features/prayer_times/data/prayer_times_repository.dart';
import 'features/prayer_times/presentation/bloc/prayer_times_bloc.dart';
import 'features/prayer_times/presentation/bloc/prayer_times_event.dart';
import 'core/services/audio/radio_player.dart';
import 'features/radio/data/radio_api.dart';
import 'features/radio/data/radio_favorites.dart';
import 'features/radio/data/radio_local_cache.dart';
import 'features/radio/data/radio_repository.dart';
import 'features/radio/presentation/cubit/radio_cubit.dart';
import 'screens/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Local storage first: the radio list and the prayer times are read from
  // here before any network call is made.
  await _startLocalStorage();

  // Both of these do nothing until the keys in
  // lib/core/config/app_backend_config.dart are filled in.
  await FirebaseBootstrap.init();
  await initSupabaseIfConfigured();

  // Cloud favourites: null when Firebase is off or failed, and the radio tab
  // then behaves exactly as it did before.
  final favorites = await createRadioFavoritesStore();

  // The live streams. One player for the whole app; the cubit disposes it.
  final player = JustAudioRadioPlayer();

  runApp(IslamiApp(favorites: favorites, player: player));
}

Future<void> _startLocalStorage() async {
  try {
    await HiveService.init();
  } on Object catch (error) {
    // A storage problem must not stop the app; the screens fall back to
    // network-only and keep working.
    debugPrint('[hive] could not open the boxes: $error');
  }
}

class IslamiApp extends StatelessWidget {
  const IslamiApp({super.key, this.favorites, this.player});

  /// Firestore favourites, or null when Firebase is off or failed.
  final RadioFavoritesStore? favorites;

  /// The audio player behind the play / stop buttons.
  final RadioPlayer? player;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<RadioCubit>(
          create: (_) => RadioCubit(
            RadioRepositoryImpl(
              api: RadioApi(ApiClient()),
              cache: HiveRadioCache(),
            ),
            favorites: favorites,
            player: player,
          )..load(),
        ),
        BlocProvider<PrayerTimesBloc>(
          create: (_) => PrayerTimesBloc(
            repository: PrayerTimesRepositoryImpl(
              api: PrayerTimesApi(ApiClient()),
              cache: SqlitePrayerTimesCache(),
            ),
          )..add(const PrayerTimesRequested()),
        ),
      ],
      child: MaterialApp(
        title: 'Islami App',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const SplashScreen(),
      ),
    );
  }
}
