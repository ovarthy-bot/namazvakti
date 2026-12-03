import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/app_exception.dart';
import '../../core/constants.dart';
import '../models/prayer_times.dart';

/// Fetches monthly prayer times from the Aladhan API.
class AladhanService {
  AladhanService({http.Client? client, this.timeout = AppConstants.requestTimeout})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  static final RegExp _timePattern = RegExp(r'^\d{2}:\d{2}$');

  /// GET https://api.aladhan.com/v1/calendar/{year}/{month}
  Future<List<DailyTimes>> fetchMonth({
    required int year,
    required int month,
    double latitude = AppConstants.defaultLatitude,
    double longitude = AppConstants.defaultLongitude,
    int method = AppConstants.calculationMethod,
  }) async {
    final uri = Uri.https('api.aladhan.com', '/v1/calendar/$year/$month', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'method': method.toString(),
    });

    final http.Response response;
    try {
      response = await _client.get(uri).timeout(timeout);
    } on TimeoutException catch (e) {
      throw NetworkException('İstek zaman aşımına uğradı', e);
    } on http.ClientException catch (e) {
      throw NetworkException('İnternet bağlantısı yok', e);
    }

    if (response.statusCode != 200) {
      throw ServerException(
        response.statusCode,
        'Sunucu hatası: ${response.statusCode}',
      );
    }

    return _parse(response.body);
  }

  /// Parses the calendar payload. Visible for testing.
  static List<DailyTimes> parse(String body) => _parse(body);

  static List<DailyTimes> _parse(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw const ParseException('Beklenmeyen yanıt biçimi');
      }
      final data = decoded['data'];
      if (data is! List) {
        throw const ParseException('Yanıtta "data" listesi yok');
      }
      return data.map((item) => _parseDay(item as Map<String, dynamic>)).toList();
    } on AppException {
      rethrow;
    } catch (e) {
      throw ParseException('Yanıt çözümlenemedi', e);
    }
  }

  static DailyTimes _parseDay(Map<String, dynamic> day) {
    final timings = day['timings'] as Map<String, dynamic>;
    final gregorian = (day['date'] as Map<String, dynamic>)['gregorian']
        as Map<String, dynamic>;

    // Aladhan dates look like "07-11-2026" (dd-MM-yyyy).
    final dateParts = (gregorian['date'] as String).split('-');
    final date = DateTime(
      int.parse(dateParts[2]),
      int.parse(dateParts[1]),
      int.parse(dateParts[0]),
    );

    String time(String key) {
      // Raw value can be "05:12 (EET)"; keep only "HH:mm".
      final raw = (timings[key] as String).split(' ').first;
      if (!_timePattern.hasMatch(raw)) {
        throw ParseException('Geçersiz saat değeri: $key=$raw');
      }
      return raw;
    }

    return DailyTimes(
      date: date,
      fajr: time('Fajr'),
      sunrise: time('Sunrise'),
      dhuhr: time('Dhuhr'),
      asr: time('Asr'),
      maghrib: time('Maghrib'),
      isha: time('Isha'),
    );
  }

  void close() => _client.close();
}
