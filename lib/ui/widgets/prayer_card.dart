import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../domain/prayer_schedule.dart';

/// Large card for a non-next prayer, with generous spacing.
class PrayerCard extends StatelessWidget {
  const PrayerCard({super.key, required this.slot});

  final PrayerSlot slot;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${slot.kind.label} ${slot.hhmm}',
      child: Container(
        margin: const EdgeInsets.only(bottom: 24),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.white, width: 2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(slot.kind.label, style: AppText.cardLabel),
            Text(slot.hhmm, style: AppText.cardTime),
          ],
        ),
      ),
    );
  }
}
