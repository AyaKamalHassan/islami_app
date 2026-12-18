import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/bg_wrapper.dart';
import '../../features/prayer_times/data/models/prayer_times.dart';
import '../../features/prayer_times/presentation/bloc/prayer_times_bloc.dart';
import '../../features/prayer_times/presentation/bloc/prayer_times_event.dart';
import '../../features/prayer_times/presentation/bloc/prayer_times_state.dart';

/// Same layout as before. The card now reads real values from
/// [PrayerTimesBloc] (SQLite copy first, then aladhan.com), and the countdown
/// refreshes itself every minute.
class TimeScreen extends StatefulWidget {
  const TimeScreen({super.key});

  @override
  State<TimeScreen> createState() => _TimeScreenState();
}

class _TimeScreenState extends State<TimeScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BgWrapper(
      backgroundImage: 'assets/images/timebg.png',
      child: BlocBuilder<PrayerTimesBloc, PrayerTimesState>(
        builder: (context, state) {
          final times = state is PrayerTimesSuccess ? state.times : null;
          final message = switch (state) {
            PrayerTimesSuccess(:final warning) => warning,
            PrayerTimesFailure(:final message) => message,
            _ => null,
          };

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // كارت مواقيت الصلاة المنحني 390x301
                Center(
                  child: SizedBox(
                    width: 390,
                    height: 301,
                    child: Stack(
                      children: [
                        Container(
                          width: 390,
                          height: 301,
                          decoration: BoxDecoration(
                            color: const Color(0xFF856B3F),
                            borderRadius: BorderRadius.circular(40),
                          ),
                          padding: const EdgeInsets.only(left: 22, right: 22, top: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                times?.gregorianLabel ?? '-- --,\n----',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'Janna',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  height: 1.2,
                                ),
                              ),
                              Text(
                                times?.hijriLabel ?? '-- --,\n----',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'Janna',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),

                        Positioned.fill(
                          child: ClipPath(
                            clipper: PrayCardCustomClipper(),
                            child: Container(
                              color: AppColors.gold,
                              child: Column(
                                children: [
                                  const SizedBox(height: 10),
                                  const Text(
                                    'Pray Time',
                                    style: TextStyle(
                                      color: Color(0xFF6B5328),
                                      fontFamily: 'Janna',
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    times?.weekday ?? '',
                                    style: const TextStyle(
                                      color: AppColors.black,
                                      fontFamily: 'Janna',
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                  const SizedBox(height: 10),

                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                    child: Row(
                                      children: _buildPrayerItems(times),
                                    ),
                                  ),

                                  const Spacer(),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 12.0),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          'Next Pray - ${_nextLabel(times)}',
                                          style: const TextStyle(
                                            color: AppColors.black,
                                            fontFamily: 'Janna',
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(
                                          Icons.volume_off_rounded,
                                          color: AppColors.black,
                                          size: 20,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                if (message != null) ...[
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            message,
                            style: const TextStyle(
                              fontFamily: 'Janna',
                              fontSize: 11,
                              color: Colors.white70,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => context
                              .read<PrayerTimesBloc>()
                              .add(const PrayerTimesRequested(forceRefresh: true)),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              'Retry',
                              style: TextStyle(
                                fontFamily: 'Janna',
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.gold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6.0),
                  child: Text(
                    'Azkar',
                    style: TextStyle(
                      fontFamily: 'Janna',
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _buildAzkarCard('Evening Azkar', 'assets/images/evening_azkar.png'),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _buildAzkarCard('Morning Azkar', 'assets/images/morning_azkar.png'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  /// The five rows the original card had, now fed by the API answer.
  List<Widget> _buildPrayerItems(PrayerTimes? times) {
    final slots = times?.slots ?? const <PrayerSlot>[];
    final nextKey = times?.nextPrayer(DateTime.now())?.key;

    if (slots.isEmpty) {
      return <Widget>[
        for (final label in const ['Sunrise', 'Dhuhr', 'ASR', 'Maghrib', 'Isha'])
          _buildPrayerItem(label, '--:--', '', false),
      ];
    }

    return <Widget>[
      for (final slot in slots)
        _buildPrayerItem(slot.label, slot.time, slot.period, slot.key == nextKey),
    ];
  }

  String _nextLabel(PrayerTimes? times) {
    final next = times?.nextPrayer(DateTime.now());
    return next?.remaining ?? '--:--';
  }

  static Widget _buildPrayerItem(String title, String time, String period, bool isActive) {
    return Container(
      width: isActive ? 100 : 76,
      height: isActive ? 130 : 110,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isActive
              ? [const Color(0xFF4A4234), const Color(0xFF28231C)]
              : [const Color(0xFF6B583E), const Color(0xFF3E3322)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 11, fontFamily: 'Janna')),
          const SizedBox(height: 2),
          Text(
            time,
            style: TextStyle(
              color: Colors.white,
              fontSize: isActive ? 22 : 16,
              fontWeight: FontWeight.bold,
              fontFamily: 'Janna',
            ),
          ),
          Text(period, style: const TextStyle(color: Colors.white70, fontSize: 10, fontFamily: 'Janna')),
        ],
      ),
    );
  }

  static Widget _buildAzkarCard(String title, String imagePath) {
    return Container(
      height: 245,
      decoration: BoxDecoration(
        color: const Color(0xFF202020).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.5), width: 1.5),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: Image.asset(
              imagePath,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(Icons.nights_stay, color: AppColors.gold, size: 70),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.white,
              fontFamily: 'Janna',
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class PrayCardCustomClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    double w = size.width;
    double h = size.height;

    path.moveTo(0, 68);
    path.quadraticBezierTo(w * 0.23, 68, w * 0.28, 28);
    path.quadraticBezierTo(w * 0.32, 0, w * 0.44, 0);
    path.lineTo(w * 0.56, 0);
    path.quadraticBezierTo(w * 0.68, 0, w * 0.72, 28);
    path.quadraticBezierTo(w * 0.77, 68, w, 68);
    path.lineTo(w, h - 35);
    path.quadraticBezierTo(w, h, w - 35, h);
    path.lineTo(35, h);
    path.quadraticBezierTo(0, h, 0, h - 35);
    path.close();

    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
