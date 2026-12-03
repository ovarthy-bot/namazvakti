import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_theme.dart';
import '../core/constants.dart';
import '../providers/prayer_providers.dart';
import 'widgets/countdown_view.dart';
import 'widgets/error_view.dart';
import 'widgets/prayer_card.dart';

class PrayerScreen extends ConsumerWidget {
  const PrayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final monthly = ref.watch(monthlyTimesProvider);
    ref.watch(widgetSyncProvider);

    return Scaffold(
      backgroundColor: AppColors.black,
      body: SafeArea(
        child: monthly.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.yellow),
          ),
          error: (_, _) => ErrorView(
            onRetry: () => ref.invalidate(monthlyTimesProvider),
          ),
          data: (result) => _Home(fromCache: result.fromCache),
        ),
      ),
    );
  }
}

class _Home extends ConsumerWidget {
  const _Home({required this.fromCache});

  final bool fromCache;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final others = ref.watch(otherPrayersProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              fromCache
                  ? 'Çevrimdışı: kayıtlı vakitler'
                  : AppConstants.defaultCityName,
              style: fromCache ? AppText.notice : AppText.body,
              textAlign: TextAlign.center,
            ),
          ),
          const Expanded(
            flex: 5,
            child: Center(child: CountdownView()),
          ),
          Expanded(
            flex: 4,
            child: ListView(
              padding: const EdgeInsets.only(top: 8),
              children: [for (final slot in others) PrayerCard(slot: slot)],
            ),
          ),
        ],
      ),
    );
  }
}
