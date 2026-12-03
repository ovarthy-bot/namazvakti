import '../data/models/prayer_times.dart';

/// The five displayed times: Güneş, Öğle, İkindi, Akşam, Yatsı.
enum PrayerKind { sunrise, dhuhr, asr, maghrib, isha }

extension PrayerKindLabel on PrayerKind {
  String get label => switch (this) {
        PrayerKind.sunrise => 'Güneş',
        PrayerKind.dhuhr => 'Öğle',
        PrayerKind.asr => 'İkindi',
        PrayerKind.maghrib => 'Akşam',
        PrayerKind.isha => 'Yatsı',
      };

  /// Dative form used in "Güneş'e kalan süre".
  String get dative => switch (this) {
        PrayerKind.sunrise => "Güneş'e",
        PrayerKind.dhuhr => "Öğle'ye",
        PrayerKind.asr => "İkindi'ye",
        PrayerKind.maghrib => "Akşam'a",
        PrayerKind.isha => "Yatsı'ya",
      };
}

/// A prayer with its concrete start time.
class PrayerSlot {
  const PrayerSlot(this.kind, this.at);

  final PrayerKind kind;
  final DateTime at;

  String get hhmm =>
      '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is PrayerSlot && other.kind == kind && other.at == at;

  @override
  int get hashCode => Object.hash(kind, at);
}

/// The upcoming prayer. Equal values compare equal, so providers that
/// depend on it only notify when the prayer actually changes.
class NextPrayer {
  const NextPrayer(this.kind, this.at);

  final PrayerKind kind;
  final DateTime at;

  @override
  bool operator ==(Object other) =>
      other is NextPrayer && other.kind == kind && other.at == at;

  @override
  int get hashCode => Object.hash(kind, at);
}

/// Pure schedule logic, no Flutter dependencies.
abstract final class PrayerSchedule {
  static List<PrayerSlot> slotsFor(DailyTimes day) => [
        _slot(PrayerKind.sunrise, day.sunrise, day.date),
        _slot(PrayerKind.dhuhr, day.dhuhr, day.date),
        _slot(PrayerKind.asr, day.asr, day.date),
        _slot(PrayerKind.maghrib, day.maghrib, day.date),
        _slot(PrayerKind.isha, day.isha, day.date),
      ];

  static PrayerSlot _slot(PrayerKind kind, String hhmm, DateTime date) {
    final parts = hhmm.split(':');
    return PrayerSlot(
      kind,
      DateTime(date.year, date.month, date.day, int.parse(parts[0]), int.parse(parts[1])),
    );
  }

  /// Finds the entry for [date]'s calendar day, or null if absent.
  static DailyTimes? dayFor(List<DailyTimes> days, DateTime date) {
    for (final d in days) {
      if (d.date.year == date.year &&
          d.date.month == date.month &&
          d.date.day == date.day) {
        return d;
      }
    }
    return null;
  }

  /// Next prayer after [now]. After Isha it uses tomorrow's Güneş. If
  /// tomorrow is missing from [days] (month end), it approximates with today's
  /// Güneş plus 24 hours.
  static NextPrayer? next(List<DailyTimes> days, DateTime now) {
    final today = dayFor(days, now);
    if (today != null) {
      for (final slot in slotsFor(today)) {
        if (slot.at.isAfter(now)) return NextPrayer(slot.kind, slot.at);
      }
    }

    final tomorrow = dayFor(days, DateTime(now.year, now.month, now.day + 1));
    if (tomorrow != null) {
      final sunrise = slotsFor(tomorrow).first;
      return NextPrayer(sunrise.kind, sunrise.at);
    }

    if (today != null) {
      final sunrise = slotsFor(today).first.at;
      return NextPrayer(
        PrayerKind.sunrise,
        DateTime(sunrise.year, sunrise.month, sunrise.day + 1, sunrise.hour, sunrise.minute),
      );
    }
    return null;
  }

  /// Whole minutes left until [target], rounded up so the display reads
  /// 00:00 only at the prayer moment itself.
  static int minutesUntil(DateTime target, DateTime now) {
    final ms = target.difference(now).inMilliseconds;
    if (ms <= 0) return 0;
    return (ms + 59999) ~/ 60000;
  }

  /// Formats whole minutes as HH:MM.
  static String formatMinutes(int minutes) {
    final safe = minutes < 0 ? 0 : minutes;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(safe ~/ 60)}:${two(safe % 60)}';
  }
}
