import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:namazvakti/core/app_exception.dart';
import 'package:namazvakti/data/repositories/prayer_repository.dart';
import 'package:namazvakti/data/services/aladhan_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _payload() => jsonEncode({
      'code': 200,
      'status': 'OK',
      'data': [
        {
          'timings': {
            'Fajr': '05:12 (EET)',
            'Sunrise': '06:40 (EET)',
            'Dhuhr': '12:20 (EET)',
            'Asr': '15:05 (EET)',
            'Maghrib': '17:02 (EET)',
            'Isha': '18:30 (EET)',
          },
          'date': {
            'gregorian': {'date': '07-11-2026'},
          },
        },
      ],
    });

void main() {
  group('AladhanService', () {
    test('parses timings, strips timezone suffix and reads date', () async {
      final client = MockClient((req) async {
        expect(req.url.host, 'api.aladhan.com');
        expect(req.url.path, '/v1/calendar/2026/11');
        expect(req.url.queryParameters['method'], '13');
        return http.Response(_payload(), 200);
      });
      final service = AladhanService(client: client);

      final days = await service.fetchMonth(year: 2026, month: 11);

      expect(days, hasLength(1));
      expect(days.first.dateKey, '2026-11-07');
      expect(days.first.fajr, '05:12');
      expect(days.first.isha, '18:30');
    });

    test('throws ServerException on non-200', () async {
      final service = AladhanService(
        client: MockClient((_) async => http.Response('oops', 500)),
      );
      expect(
        () => service.fetchMonth(year: 2026, month: 11),
        throwsA(isA<ServerException>()),
      );
    });

    test('throws NetworkException when the client fails', () async {
      final service = AladhanService(
        client: MockClient((_) async => throw http.ClientException('no net')),
      );
      expect(
        () => service.fetchMonth(year: 2026, month: 11),
        throwsA(isA<NetworkException>()),
      );
    });

    test('throws ParseException on malformed JSON', () async {
      final service = AladhanService(
        client: MockClient((_) async => http.Response('{not json', 200)),
      );
      expect(
        () => service.fetchMonth(year: 2026, month: 11),
        throwsA(isA<ParseException>()),
      );
    });

    test('throws ParseException on invalid time value', () {
      final bad = jsonDecode(_payload()) as Map<String, dynamic>;
      ((bad['data'] as List).first['timings'] as Map)['Fajr'] = 'abc';
      expect(
        () => AladhanService.parse(jsonEncode(bad)),
        throwsA(isA<ParseException>()),
      );
    });
  });

  group('PrayerRepository', () {
    test('saves fetched month and serves it from cache when offline', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final online = PrayerRepository(
        service: AladhanService(
          client: MockClient((_) async => http.Response(_payload(), 200)),
        ),
        preferences: prefs,
      );
      final first = await online.getMonth(year: 2026, month: 11);
      expect(first.fromCache, isFalse);

      final offline = PrayerRepository(
        service: AladhanService(
          client: MockClient((_) async => throw http.ClientException('down')),
        ),
        preferences: prefs,
      );
      final second = await offline.getMonth(year: 2026, month: 11);
      expect(second.fromCache, isTrue);
      expect(second.times.first.dhuhr, '12:20');
    });

    test('rethrows NetworkException when offline with no cache', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = PrayerRepository(
        service: AladhanService(
          client: MockClient((_) async => throw http.ClientException('down')),
        ),
        preferences: prefs,
      );
      expect(
        () => repo.getMonth(year: 2026, month: 12),
        throwsA(isA<NetworkException>()),
      );
    });
  });
}
