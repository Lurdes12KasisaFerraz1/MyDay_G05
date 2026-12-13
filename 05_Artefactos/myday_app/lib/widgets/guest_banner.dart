import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import 'app_text.dart';

/// Faixa "Estás como convidado" com o botão Criar conta (ecrã 04b do mockup).
class GuestBanner extends StatelessWidget {
  const GuestBanner({super.key, required this.onCreateAccount});

  final VoidCallback? onCreateAccount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: const Color(0x1FF2B33D),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x59F2B33D)),
      ),
      child: Row(
        children: [
          const Icon(Icons.person_outline_rounded, color: Color(0xFFF2B33D)),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  'Estás como convidado',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white),
                ),
                SizedBox(height: 2),
                AppText('Só vês conteúdo público.',
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          FilledButton(
            onPressed: onCreateAccount,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999)),
            ),
            child: const AppText('Criar conta',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
