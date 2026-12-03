import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:namazvakti/data/models/prayer_times.dart';
import 'package:namazvakti/widget/home_widget_sync.dart';

void main() {
  test('schedule JSON contains only upcoming prayers in order', () {
    final day = DailyTimes(
      date: DateTime(2026, 11, 7),
      fajr: '05:12',
      sunrise: '06:40',
      dhuhr: '12:20',
      asr: '15:05',
      maghrib: '17:02',
      isha: '18:30',
    );

    final json = HomeWidgetSync.buildScheduleJson(
      [day],
      DateTime(2026, 11, 7, 13),
    );
    final entries = (jsonDecode(json) as List).cast<Map<String, dynamic>>();

    expect(entries.map((e) => e['n']), ['İkindi', 'Akşam', 'Yatsı']);
    expect(
      entries[1]['t'],
      DateTime(2026, 11, 7, 17, 2).millisecondsSinceEpoch,
    );
  });

  test('falls back to tomorrow approximate Güneş after month-end Yatsı', () {
    final lastDay = DailyTimes(
      date: DateTime(2026, 11, 30),
      fajr: '06:33',
      sunrise: '08:06',
      dhuhr: '12:59',
      asr: '15:24',
      maghrib: '17:41',
      isha: '19:08',
    );

    final json = HomeWidgetSync.buildScheduleJson(
      [lastDay],
      DateTime(2026, 11, 30, 21, 47),
    );
    final entries = (jsonDecode(json) as List).cast<Map<String, dynamic>>();

    expect(entries.length, 1);
    expect(entries.first['n'], 'Güneş');
    expect(
      entries.first['t'],
      DateTime(2026, 12, 1, 8, 6).millisecondsSinceEpoch,
    );
  });

  test('imsak schedule JSON contains upcoming fajr timestamps with month-end fallback', () {
    final lastDay = DailyTimes(
      date: DateTime(2026, 11, 30),
      fajr: '06:33',
      sunrise: '08:06',
      dhuhr: '12:59',
      asr: '15:24',
      maghrib: '17:41',
      isha: '19:08',
    );

    final json = HomeWidgetSync.buildImsakScheduleJson(
      [lastDay],
      DateTime(2026, 11, 30, 21, 47),
    );
    final times = (jsonDecode(json) as List).cast<int>();

    expect(times, [DateTime(2026, 12, 1, 6, 33).millisecondsSinceEpoch]);
  });
}
