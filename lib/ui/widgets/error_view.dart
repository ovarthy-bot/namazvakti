import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

/// Shown when no network and no cached month exist.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Vakitler alınamadı.\nİnternet bağlantınızı kontrol edip tekrar deneyin.',
              style: AppText.body,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 72,
              child: ElevatedButton(
                onPressed: onRetry,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.yellow,
                  foregroundColor: AppColors.black,
                  textStyle: AppText.button,
                ),
                child: const Text('Tekrar dene'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
