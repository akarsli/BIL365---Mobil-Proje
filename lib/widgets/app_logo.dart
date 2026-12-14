import 'package:flutter/material.dart';

import '../theme/app_text_styles.dart';
import 'clock_mark.dart';

/// Giriş ve kayıt ekranlarının üstündeki logo ve başlık.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, required this.subtitle});

  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const ClockMark(size: 96, live: true),
        const SizedBox(height: 16),
        const Text('OfisSaati', style: AppTextStyles.headline),
        const SizedBox(height: 4),
        Text(subtitle,
            style: AppTextStyles.caption, textAlign: TextAlign.center),
      ],
    );
  }
}
