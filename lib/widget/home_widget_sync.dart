import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

import '../data/models/prayer_times.dart';
import '../domain/prayer_schedule.dart';

/// Pushes the upcoming prayer schedule to the Android home widget.
///
/// The widget reads this list natively, so it can keep the countdown correct
/// even when the app is closed. Each entry is {"n": label, "t": epochMillis}.
abstract final class HomeWidgetSync {
  static const scheduleKey = 'prayer_schedule';
  static const imsakScheduleKey = 'imsak_schedule';
  static const morningChannel = MethodChannel('com.onur.namazvakti/morning');
  static const androidProviderName = 'PrayerWidgetProvider';
  static const qualifiedProviderName = 'com.onur.namazvakti.PrayerWidgetProvider';

  /// Flattens every prayer of [days] that is still upcoming after [now].
  /// At month-end (after the last day's Yatsı), falls back to [PrayerSchedule.next]
  /// so the widget still shows tomorrow's approximate Güneş instead of "Vakit yok".
  static String buildScheduleJson(List<DailyTimes> days, DateTime now) {
    final entries = <Map<String, Object>>[];
    for (final day in days) {
      for (final slot in PrayerSchedule.slotsFor(day)) {
        if (slot.at.isAfter(now)) {
          entries.add({
            'n': slot.kind.label,
            't': slot.at.millisecondsSinceEpoch,
          });
        }
      }
    }
    if (entries.isEmpty && days.isNotEmpty) {
      final fallback = PrayerSchedule.next(days, now);
      if (fallback != null) {
        entries.add({
          'n': fallback.kind.label,
          't': fallback.at.millisecondsSinceEpoch,
        });
      }
    }
    return jsonEncode(entries);
  }

  /// Flattens every upcoming İmsak (fajr) timestamp for the morning bird-sound
  /// alarm, independently of the widget/UI display schedule (which shows Güneş).
  static String buildImsakScheduleJson(List<DailyTimes> days, DateTime now) {
    final times = <int>[];
    for (final day in days) {
      final parts = day.fajr.split(':');
      final at = DateTime(
        day.date.year,
        day.date.month,
        day.date.day,
        int.parse(parts[0]),
        int.parse(parts[1]),
      );
      if (at.isAfter(now)) {
        times.add(at.millisecondsSinceEpoch);
      }
    }
    if (times.isEmpty && days.isNotEmpty) {
      final today = PrayerSchedule.dayFor(days, now) ?? days.last;
      final parts = today.fajr.split(':');
      final tomorrowFajr = DateTime(
        today.date.year,
        today.date.month,
        today.date.day + 1,
        int.parse(parts[0]),
        int.parse(parts[1]),
      );
      if (tomorrowFajr.isAfter(now)) {
        times.add(tomorrowFajr.millisecondsSinceEpoch);
      }
    }
    return jsonEncode(times);
  }

  /// Saves the schedule and asks the widget to redraw. Failures are swallowed
  /// because the widget is optional and must never break the app.
  static Future<void> push(List<DailyTimes> days, {DateTime? now}) async {
    try {
      final current = now ?? DateTime.now();
      final json = buildScheduleJson(days, current);
      final imsakJson = buildImsakScheduleJson(days, current);
      await HomeWidget.saveWidgetData<String>(scheduleKey, json);
      await HomeWidget.saveWidgetData<String>(imsakScheduleKey, imsakJson);
      await HomeWidget.updateWidget(
        androidName: androidProviderName,
        qualifiedAndroidName: qualifiedProviderName,
      );
      // Re-arm the native İmsak notification from the fresh schedule.
      await morningChannel.invokeMethod<void>('schedule');
    } catch (_) {
      // No widget host or platform channel available (tests, iOS, desktop).
    }
  }
}
