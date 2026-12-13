import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/app_images.dart';
import 'app_text.dart';
import 'round_icon_button.dart';

/// Cabeçalho do ecrã de recuperação da palavra-passe.
class AuthHeader extends StatelessWidget {
  const AuthHeader(
      {super.key,
      required this.icon,
      required this.title,
      required this.subtitle});

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            RoundIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: 'Voltar',
              onPressed: () => Navigator.maybePop(context),
            ),
            Image.asset(AppImages.logoIcon, height: 30),
          ],
        ),
        const SizedBox(height: 28),
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(18),
            boxShadow: AppColors.primaryGlow,
          ),
          child: Icon(icon, color: Colors.white, size: 28),
        ),
        const SizedBox(height: 18),
        AppText(title, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 6),
        AppText(subtitle,
            style: const TextStyle(
                fontSize: 15, height: 1.45, color: AppColors.textSecondary)),
      ],
    );
  }
}
