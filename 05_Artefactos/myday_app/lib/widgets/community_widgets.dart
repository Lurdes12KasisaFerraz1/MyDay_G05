import 'package:flutter/material.dart';

import '../models/user.dart';
import '../utils/app_colors.dart';
import '../utils/app_images.dart';
import 'app_text.dart';
import 'person_avatar.dart';

/// Partes do ecrã Comunidade: secção Seguem-te e faixa do desafio.
/// "Seguem-te": quem te segue e ainda não segues (mockup 09b).
class FollowersSection extends StatelessWidget {
  const FollowersSection({super.key, required this.people, required this.onFollow});

  final List<User> people;
  final ValueChanged<User> onFollow;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText('Seguem-te', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 20)),
        const SizedBox(height: 8),
        for (final person in people)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                PersonAvatar.user(person, radius: 21),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        person.name,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                      const AppText(
                        'Segue-te · ainda não a segues',
                        style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => onFollow(person),
                  child: const AppText(
                    'Seguir',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.link),
                  ),
                ),
              ],
            ),
          ),
        const Divider(color: AppColors.surfaceBorder, height: 16),
      ],
    );
  }
}

class ChallengeBanner extends StatelessWidget {
  const ChallengeBanner({
    super.key,
    required this.title,
    required this.label,
    required this.isParticipating,
    required this.onParticipate,
  });

  final String title;

  /// "Desafio do mês" ou "Desafio da semana".
  final String label;

  /// Já inscrito: o botão passa a "A participar" (mockup 09).
  final bool isParticipating;
  final VoidCallback onParticipate;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 150,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(AppImages.classroom, fit: BoxFit.cover, errorBuilder: AppImages.fallback),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xF50B0B0E), Color(0xBF0B0B0E), Color(0x260B0B0E)],
                  stops: [0, 0.55, 1],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: 230,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 128,
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.gold,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: AppText(
                        label,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF3D2800)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    AppText(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18, height: 1.25, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                    const Spacer(),
                    SizedBox(
                      height: 34,
                      child: FilledButton(
                        onPressed: onParticipate,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0B1F44),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                        child: AppText(isParticipating ? 'A participar' : 'Participar'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
