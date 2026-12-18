import 'package:hive_flutter/hive_flutter.dart';

/// Opens the Hive boxes once at start-up and hands them out afterwards.
///
/// Boxes are opened without code generation on purpose: the cached payloads
/// are plain JSON strings, which keeps the project free of build_runner.
class HiveService {
  HiveService._();

  /// Small key/value box: chosen tab, chosen station, chosen reciter.
  static const String settingsBoxName = 'islami_settings';

  /// Cache of the radio API answers.
  static const String radioCacheBoxName = 'islami_radio_cache';

  static bool _isReady = false;

  /// True once [init] has finished. Everything that touches Hive checks this,
  /// so the app still works if storage could not be opened.
  static bool get isReady => _isReady;

  static Future<void> init() async {
    if (_isReady) return;
    await Hive.initFlutter();
    await Hive.openBox<dynamic>(settingsBoxName);
    await Hive.openBox<dynamic>(radioCacheBoxName);
    _isReady = true;
  }

  static Box<dynamic>? get settings => _isReady ? Hive.box<dynamic>(settingsBoxName) : null;

  static Box<dynamic>? get radioCache => _isReady ? Hive.box<dynamic>(radioCacheBoxName) : null;

  static Future<void> close() async {
    await Hive.close();
    _isReady = false;
  }
}
