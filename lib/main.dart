import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app_theme.dart';
import 'providers/prayer_providers.dart';
import 'ui/prayer_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const NamazVaktiApp(),
    ),
  );

  // Android 13+ needs runtime permission for the İmsak notification.
  unawaited(
    const MethodChannel('com.onur.namazvakti/morning')
        .invokeMethod<void>('requestNotificationPermission')
        .catchError((_) {}),
  );
}

class NamazVaktiApp extends StatelessWidget {
  const NamazVaktiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Namaz Vakitleri',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const PrayerScreen(),
    );
  }
}
