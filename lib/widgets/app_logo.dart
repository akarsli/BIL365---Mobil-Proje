import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Giriş ve kayıt ekranlarının üstündeki logo ve başlık.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, required this.subtitle});

  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.event_available,
              size: 44, color: Colors.white),
        ),
        const SizedBox(height: 16),
        const Text('OfisSaati', style: AppTextStyles.headline),
        const SizedBox(height: 4),
        Text(subtitle,
            style: AppTextStyles.caption, textAlign: TextAlign.center),
      ],
    );
  }
}
