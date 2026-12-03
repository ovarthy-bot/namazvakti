import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_exception.dart';
import '../../core/constants.dart';
import '../models/prayer_times.dart';
import '../services/aladhan_service.dart';

/// Result of a monthly lookup. [fromCache] is true when the network failed
/// and previously saved data was returned instead.
class MonthResult {
  const MonthResult(this.times, {required this.fromCache});

  final List<DailyTimes> times;
  final bool fromCache;
}

/// Cache-first repository: tries the network, saves the result locally, and
/// falls back to the saved month when the device is offline.
class PrayerRepository {
  const PrayerRepository({
    required this.service,
    required this.preferences,
  });

  final AladhanService service;
  final SharedPreferences preferences;

  String _key(int year, int month, double lat, double lon) =>
      'prayer_${year}_${month}_${lat.toStringAsFixed(3)}_${lon.toStringAsFixed(3)}';

  Future<MonthResult> getMonth({
    required int year,
    required int month,
    double latitude = AppConstants.defaultLatitude,
    double longitude = AppConstants.defaultLongitude,
  }) async {
    final key = _key(year, month, latitude, longitude);

    try {
      final times = await service.fetchMonth(
        year: year,
        month: month,
        latitude: latitude,
        longitude: longitude,
      );
      await _save(key, times);
      return MonthResult(times, fromCache: false);
    } on NetworkException {
      final cached = _load(key);
      if (cached != null) return MonthResult(cached, fromCache: true);
      rethrow;
    }
  }

  Future<void> _save(String key, List<DailyTimes> times) async {
    final encoded = jsonEncode(times.map((t) => t.toJson()).toList());
    await preferences.setString(key, encoded);
  }

  /// Returns null when nothing is cached or the cached value is corrupt.
  List<DailyTimes>? _load(String key) {
    final raw = preferences.getString(key);
    if (raw == null) return null;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => DailyTimes.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return null;
    }
  }
}
