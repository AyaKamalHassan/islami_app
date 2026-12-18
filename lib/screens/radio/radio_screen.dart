import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/bg_wrapper.dart';
import '../../features/radio/presentation/cubit/radio_cubit.dart';
import '../../features/radio/presentation/cubit/radio_state.dart';

/// Same layout as before. The difference is where the data comes from:
/// [RadioCubit] loads the stations and the reciters (Hive copy first, then the
/// mp3quran API) and remembers the open tab and the chosen item.
class RadioScreen extends StatelessWidget {
  const RadioScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BgWrapper(
      backgroundImage: 'assets/images/silhouette-woman-reading-quran.png',
      child: BlocBuilder<RadioCubit, RadioState>(
        builder: (context, state) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => context.read<RadioCubit>().selectTab(0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: state.tabIndex == 0
                                  ? AppColors.gold
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Radio',
                              style: TextStyle(
                                fontFamily: 'Janna',
                                fontWeight: FontWeight.bold,
                                color: state.tabIndex == 0
                                    ? AppColors.black
                                    : AppColors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => context.read<RadioCubit>().selectTab(1),
                          child: Container(
                            decoration: BoxDecoration(
                              color: state.tabIndex == 1
                                  ? AppColors.gold
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Reciters',
                              style: TextStyle(
                                fontFamily: 'Janna',
                                fontWeight: FontWeight.bold,
                                color: state.tabIndex == 1
                                    ? AppColors.black
                                    : AppColors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(child: _buildBody(context, state)),
            ],
          );
        },
      ),
    );
  }

  /// Star tap. The cubit puts the star back if the Firestore write fails, and
  /// the user is told that nothing was saved.
  Future<void> _toggleFavorite(BuildContext context, int stationId) async {
    final cubit = context.read<RadioCubit>();
    try {
      await cubit.toggleFavorite(stationId);
    } on Object catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not save the favourite. Check your connection.',
            style: TextStyle(fontFamily: 'Janna'),
          ),
        ),
      );
    }
  }

  /// Play / buffering / pause for one card.
  Widget _buildPlayButton(BuildContext context, RadioState state, int index) {
    final id = state.idAt(index);

    if (state.isBufferingStation(id)) {
      return const SizedBox(
        width: 42,
        height: 42,
        child: Padding(
          padding: EdgeInsets.all(10),
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppColors.black,
          ),
        ),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.read<RadioCubit>().togglePlaybackAt(index),
      child: Icon(
        state.isPlayingStation(id)
            ? Icons.pause_rounded
            : Icons.play_arrow_rounded,
        size: 42,
        color: AppColors.black,
      ),
    );
  }

  /// Volume while the station is idle, a stop button while it is playing.
  Widget _buildSecondaryButton(BuildContext context, RadioState state, int index) {
    final id = state.idAt(index);
    final isActive = state.isActiveStation(id);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: isActive ? () => context.read<RadioCubit>().stopPlayback() : null,
      child: Icon(
        isActive ? Icons.stop_rounded : Icons.volume_up_rounded,
        size: 26,
        color: AppColors.black,
      ),
    );
  }

  Widget _buildBody(BuildContext context, RadioState state) {
    if (state.isFirstLoad) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.gold),
      );
    }

    if (state.itemCount == 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                state.errorMessage ?? 'No data yet.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Janna',
                  color: AppColors.white,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => context.read<RadioCubit>().refresh(),
                child: const Text(
                  'Try again',
                  style: TextStyle(
                    fontFamily: 'Janna',
                    color: AppColors.gold,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      itemCount: state.itemCount,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final isSelected = state.isSelectedAt(index);
        return GestureDetector(
          onTap: () => context.read<RadioCubit>().selectItemAt(index),
          child: Container(
            height: 135,
            decoration: BoxDecoration(
              color: AppColors.gold,
              borderRadius: BorderRadius.circular(22),
              // The chosen card keeps a thin black frame, as before.
              border: isSelected ? Border.all(color: AppColors.black, width: 2) : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                children: [
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Opacity(
                      opacity: 0.35,
                      child: Image.asset(
                        'assets/images/Mosque-02.png',
                        fit: BoxFit.cover,
                        height: 70,
                        errorBuilder: (_, __, ___) => const SizedBox(),
                      ),
                    ),
                  ),

                  // محتوى الكارت
                  Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          state.nameAt(index),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Janna',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.black,
                          ),
                        ),
                      ),

                      // سبب توقف الصوت (رسالة قصيرة على الكارت نفسه)
                      if (state.playbackErrorFor(state.idAt(index)) != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            state.playbackErrorFor(state.idAt(index))!,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Janna',
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF7A1F1F),
                            ),
                          ),
                        ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildPlayButton(context, state, index),
                          const SizedBox(width: 24),
                          _buildSecondaryButton(context, state, index),
                        ],
                      ),
                      const SizedBox(height: 4),
                    ],
                  ),

                  // النجمة: المفضلة في Firestore (لا تظهر لو Firebase متوقف)
                  if (state.favoritesEnabled && !state.isRecitersTab)
                    Positioned(
                      top: 2,
                      right: 4,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _toggleFavorite(context, state.idAt(index)),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            state.isFavoriteStation(state.idAt(index))
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            size: 26,
                            color: AppColors.black,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
