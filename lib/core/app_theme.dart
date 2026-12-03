import 'package:flutter/material.dart';

abstract final class AppColors {
  static const black = Color(0xFF000000);
  static const white = Color(0xFFFFFFFF);
  static const yellow = Color(0xFFFFD600);
}

/// Every style here is 24 sp or larger, per the accessibility requirement.
abstract final class AppText {
  static const countdown = TextStyle(
    fontSize: 96,
    fontWeight: FontWeight.w900,
    color: AppColors.white,
    height: 1.0,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Large remaining-minutes number (or hours when 60+ minutes are left).
  static const hugeNumber = TextStyle(
    fontSize: 180,
    fontWeight: FontWeight.w900,
    color: AppColors.white,
    height: 1.0,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const unit = TextStyle(
    fontSize: 40,
    fontWeight: FontWeight.w700,
    color: AppColors.yellow,
  );

  static const label = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w600,
    color: AppColors.white,
  );

  static const labelBold = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w900,
    color: AppColors.yellow,
  );

  static const nextPrayerName = TextStyle(
    fontSize: 36,
    fontWeight: FontWeight.w800,
    color: AppColors.yellow,
  );

  static const cardLabel = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColors.white,
  );

  static const cardTime = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w900,
    color: AppColors.yellow,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const body = TextStyle(
    fontSize: 24,
    color: AppColors.white,
  );

  static const notice = TextStyle(
    fontSize: 24,
    color: AppColors.yellow,
  );

  static const button = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
  );
}

ThemeData buildAppTheme() {
  return ThemeData.dark(useMaterial3: true).copyWith(
    scaffoldBackgroundColor: AppColors.black,
    colorScheme: ColorScheme.dark(
      primary: AppColors.yellow,
      onPrimary: AppColors.black,
      surface: AppColors.black,
      onSurface: AppColors.white,
    ),
  );
}
