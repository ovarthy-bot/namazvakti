import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_theme.dart';
import '../../domain/prayer_schedule.dart';
import '../../providers/prayer_providers.dart';

/// Hero countdown: "İmsak'a kalan süre", a large remaining-time number with
/// its unit, and the prayer's clock time at the bottom.
class CountdownView extends ConsumerWidget {
  const CountdownView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(countdownProvider);
    final next = ref.watch(nextPrayerProvider);

    if (state == null || next == null) {
      return const Center(
        child: Text('Vakitler yükleniyor', style: AppText.label),
      );
    }

    final minutes = state.minutesLeft;
    final big = minutes < 60 ? '$minutes' : '${minutes ~/ 60}';
    final unit = minutes < 60
        ? 'dk kaldı'
        : 'sa ${(minutes % 60).toString().padLeft(2, '0')} dk kaldı';
    final clock = '${next.at.hour.toString().padLeft(2, '0')}:'
        '${next.at.minute.toString().padLeft(2, '0')}';

    return Semantics(
      label: '${state.kind.dative} kalan süre $big $unit',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text("${state.kind.dative} kalan süre", style: AppText.label),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [AppColors.yellow, AppColors.white],
                    ).createShader(bounds),
                    child: Text(big, style: AppText.hugeNumber),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Text(unit, style: AppText.unit),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("${state.kind.label} Vakti: ", style: AppText.label),
              Text(clock, style: AppText.labelBold),
            ],
          ),
        ],
      ),
    );
  }
}
