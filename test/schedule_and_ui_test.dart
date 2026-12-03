import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namazvakti/data/models/prayer_times.dart';
import 'package:namazvakti/data/repositories/prayer_repository.dart';
import 'package:namazvakti/domain/prayer_schedule.dart';
import 'package:namazvakti/providers/prayer_providers.dart';
import 'package:namazvakti/ui/prayer_screen.dart';

DailyTimes _day(int day, {String sunrise = '06:40'}) => DailyTimes(
      date: DateTime(2026, 11, day),
      fajr: '05:12',
      sunrise: sunrise,
      dhuhr: '12:20',
      asr: '15:05',
      maghrib: '17:02',
      isha: '18:30',
    );

void main() {
  group('PrayerSchedule', () {
    test('picks the next prayer during the day', () {
      final next = PrayerSchedule.next([_day(7)], DateTime(2026, 11, 7, 10));
      expect(next?.kind, PrayerKind.dhuhr);
      expect(next?.at, DateTime(2026, 11, 7, 12, 20));
    });

    test('after Isha uses tomorrow\'s Sunrise', () {
      final days = [_day(7), _day(8, sunrise: '06:41')];
      final next = PrayerSchedule.next(days, DateTime(2026, 11, 7, 18, 31));
      expect(next?.kind, PrayerKind.sunrise);
      expect(next?.at, DateTime(2026, 11, 8, 6, 41));
    });

    test('after Isha on the last day of the list approximates with +24h', () {
      final days = [_day(7)];
      final next = PrayerSchedule.next(days, DateTime(2026, 11, 7, 23));
      expect(next?.at, DateTime(2026, 11, 8, 6, 40));
    });

    test('returns null when no data covers now', () {
      expect(PrayerSchedule.next([], DateTime(2026, 11, 7, 10)), isNull);
    });

    test('minutes are rounded up and formatted as HH:MM', () {
      final now = DateTime(2026, 11, 7, 17, 1, 30);
      final target = DateTime(2026, 11, 7, 17, 2);
      // 30 seconds left reads as 1 minute, so 00:00 only at the prayer moment.
      expect(PrayerSchedule.minutesUntil(target, now), 1);
      expect(PrayerSchedule.minutesUntil(target, target), 0);
      expect(PrayerSchedule.formatMinutes(142), '02:22');
      expect(PrayerSchedule.formatMinutes(-3), '00:00');
    });
  });

  testWidgets('screen shows countdown, next prayer name and other prayers',
      (tester) async {
    final now = DateTime(2026, 11, 7, 10);
    // Tall surface so the lazy list builds every card.
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          monthlyTimesProvider.overrideWith(
            (ref) => MonthResult([_day(7)], fromCache: false),
          ),
          clockProvider.overrideWith((ref) => Stream.value(now)),
        ],
        child: const MaterialApp(home: PrayerScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Öğle'ye kalan süre"), findsOneWidget);
    expect(find.text('2'), findsOneWidget); // 2 hours left
    expect(find.text('sa 20 dk kaldı'), findsOneWidget);
    expect(find.text('12:20'), findsOneWidget); // next prayer clock time
    expect(find.text('Güneş'), findsOneWidget); // listed as other prayer
    expect(find.text('Yatsı'), findsOneWidget);
  });
}
