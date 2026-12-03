import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/repositories/prayer_repository.dart';
import '../data/services/aladhan_service.dart';
import '../domain/prayer_schedule.dart';
import '../widget/home_widget_sync.dart';

/// Overridden in main() with the instance loaded at startup.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

final aladhanServiceProvider = Provider<AladhanService>((ref) {
  final service = AladhanService();
  ref.onDispose(service.close);
  return service;
});

final prayerRepositoryProvider = Provider<PrayerRepository>(
  (ref) => PrayerRepository(
    service: ref.watch(aladhanServiceProvider),
    preferences: ref.watch(sharedPreferencesProvider),
  ),
);

/// Current month's timings (network first, cache fallback).
final monthlyTimesProvider = FutureProvider<MonthResult>((ref) {
  final now = DateTime.now();
  return ref
      .watch(prayerRepositoryProvider)
      .getMonth(year: now.year, month: now.month);
});

/// Keeps the Android home widget in sync with the loaded month. Watch it once
/// from the UI; it re-pushes whenever the month changes.
final widgetSyncProvider = Provider<void>((ref) {
  ref.listen(monthlyTimesProvider, fireImmediately: true, (_, next) {
    final days = next.value?.times;
    if (days != null) HomeWidgetSync.push(days);
  });
});

/// Emits the current time once per second. Only the countdown reads it.
final clockProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now());
});

/// Next prayer. Recomputed each second but equal until the prayer changes,
/// so dependents rebuild only at prayer boundaries.
final nextPrayerProvider = Provider<NextPrayer?>((ref) {
  final now = ref.watch(clockProvider).value ?? DateTime.now();
  final days = ref.watch(monthlyTimesProvider).value?.times;
  if (days == null) return null;
  return PrayerSchedule.next(days, now);
});

class CountdownState {
  const CountdownState(this.kind, this.minutesLeft);

  final PrayerKind kind;
  final int minutesLeft;

  @override
  bool operator ==(Object other) =>
      other is CountdownState &&
      other.kind == kind &&
      other.minutesLeft == minutesLeft;

  @override
  int get hashCode => Object.hash(kind, minutesLeft);
}

/// Minutes left to the next prayer. Equal within the same minute, so the
/// countdown widget rebuilds only when the displayed value changes.
final countdownProvider = Provider<CountdownState?>((ref) {
  final next = ref.watch(nextPrayerProvider);
  if (next == null) return null;
  final now = ref.watch(clockProvider).value ?? DateTime.now();
  return CountdownState(next.kind, PrayerSchedule.minutesUntil(next.at, now));
});

/// Other prayers of the day the next prayer belongs to, excluding the next
/// one itself.
final otherPrayersProvider = Provider<List<PrayerSlot>>((ref) {
  final next = ref.watch(nextPrayerProvider);
  final days = ref.watch(monthlyTimesProvider).value?.times;
  if (next == null || days == null) return const [];
  final day = PrayerSchedule.dayFor(days, next.at);
  if (day == null) return const [];
  return PrayerSchedule.slotsFor(day)
      .where((slot) => slot.at != next.at)
      .toList(growable: false);
});
