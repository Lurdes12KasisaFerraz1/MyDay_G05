import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import 'app_text.dart';

/// Texto de ligação no fundo dos formulários ("Já tens conta? Entrar").
class FooterLink extends StatelessWidget {
  const FooterLink(
      {super.key,
      required this.text,
      required this.action,
      required this.onTap});

  final String text;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AppText(text,
            style:
                const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
        TextButton(
          onPressed: onTap,
          child: AppText(
            action,
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.link),
          ),
        ),
      ],
    );
  }
}
