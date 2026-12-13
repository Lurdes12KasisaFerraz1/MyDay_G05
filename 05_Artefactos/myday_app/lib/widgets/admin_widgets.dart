import 'package:flutter/material.dart';

import '../models/challenge.dart';
import '../models/discipline.dart';
import '../models/user.dart';
import '../utils/app_colors.dart';
import '../utils/app_images.dart';
import '../utils/app_theme.dart';
import '../utils/date_formatter.dart';
import '../utils/translations.dart';
import 'app_text.dart';
import 'person_avatar.dart';
import 'round_icon_button.dart';

/// Partes do ecrã de Administração: cabeçalho, totais, contas e desafios.
class AdminHeader extends StatelessWidget {
  const AdminHeader({
    super.key,
    required this.adminName,
    required this.avatar,
    required this.onLanguage,
    required this.onLogout,
  });

  final String adminName;

  /// Foto da administradora (toca-se para a mudar).
  final Widget avatar;
  final VoidCallback onLanguage;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          avatar,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                  decoration: BoxDecoration(
                      color: AppColors.gold,
                      borderRadius: BorderRadius.circular(999)),
                  child: const AppText(
                    'Admin',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF3D2800)),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Image.asset(AppImages.logoIcon, height: 30),
                    const SizedBox(width: 10),
                    Flexible(
                        child: AppText('Administração',
                            style: Theme.of(context).textTheme.headlineMedium)),
                  ],
                ),
                AppText('$adminName · ${tr('gestão da app')}',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          RoundIconButton(
              icon: Icons.language_rounded,
              tooltip: 'Língua',
              onPressed: onLanguage),
          const SizedBox(width: 8),
          RoundIconButton(
              icon: Icons.logout_rounded,
              tooltip: 'Terminar sessão',
              onPressed: onLogout),
        ],
      ),
    );
  }
}

class AdminStatTile extends StatelessWidget {
  const AdminStatTile(
      {super.key,
      required this.value,
      required this.label,
      required this.icon});

  final int value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: AppTheme.card(radius: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: AppColors.link),
            const SizedBox(height: 6),
            AppText('$value',
                style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
            AppText(label,
                style:
                    const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

/// Botão pequeno das listas (Desbloquear, Bloquear, Remover).
class AdminActionButton extends StatelessWidget {
  const AdminActionButton(
      {super.key,
      required this.label,
      required this.onPressed,
      this.isDanger = false});

  final String label;
  final VoidCallback onPressed;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      child: AppText(
        label,
        style: TextStyle(
            fontWeight: FontWeight.w700,
            color: isDanger ? AppColors.error : AppColors.link),
      ),
    );
  }
}

class AdminCard extends StatelessWidget {
  const AdminCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.card(),
      child: Column(children: children),
    );
  }
}

class AdminUserTile extends StatelessWidget {
  const AdminUserTile(
      {super.key,
      required this.user,
      required this.subtitle,
      this.title,
      this.trailing});

  final User user;

  /// Por omissão, o nome da pessoa.
  final String? title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: PersonAvatar.user(user),
      title: AppText(
        title ?? user.name,
        style: const TextStyle(
            fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
      ),
      subtitle: AppText(subtitle,
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
      trailing: trailing,
    );
  }
}

class AdminChallengeCard extends StatelessWidget {
  const AdminChallengeCard(
      {super.key, required this.challenge, required this.onChangeStatus});

  final Challenge challenge;

  /// Recebe o estado novo: ativo (começar ou reabrir) ou terminado.
  final ValueChanged<ChallengeStatus> onChangeStatus;

  @override
  Widget build(BuildContext context) {
    final isActive = challenge.status == ChallengeStatus.active;

    // A ação que faz sentido para cada estado.
    final (actionLabel, newStatus) = switch (challenge.status) {
      ChallengeStatus.scheduled => ('Começar agora', ChallengeStatus.active),
      ChallengeStatus.active => ('Terminar agora', ChallengeStatus.finished),
      ChallengeStatus.finished => ('Reabrir', ChallengeStatus.active),
    };
    final participants = challenge.participants == 1
        ? '1 participante'
        : '${challenge.participants} participantes';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.card(
          radius: 18,
          borderColor: isActive ? AppColors.primary : AppColors.surfaceBorder),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  challenge.title,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.white),
                ),
                if (challenge.description.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  AppText(challenge.description,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textSecondary)),
                ],
                const SizedBox(height: 6),
                AppText(
                  '${DateFormatter.range(challenge.start, challenge.end)} · ${tr(participants)}',
                  style:
                      const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                const SizedBox(height: 4),
                AdminActionButton(
                  label: actionLabel,
                  isDanger: newStatus == ChallengeStatus.finished,
                  onPressed: () => onChangeStatus(newStatus),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: isActive ? AppColors.success : AppColors.glass,
              borderRadius: BorderRadius.circular(999),
            ),
            child: AppText(
              challenge.status.label,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// Uma disciplina na lista do administrador: nome, área e número de projetos.
/// Só aparece o botão Apagar quando nenhum projeto a usa.
class AdminDisciplineTile extends StatelessWidget {
  const AdminDisciplineTile(
      {super.key, required this.discipline, required this.onDelete});

  final Discipline discipline;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final projects = discipline.projectsCount == 1
        ? tr('1 projeto')
        : tr('{} projetos', [discipline.projectsCount]);
    final area = discipline.area;
    return ListTile(
      leading:
          const Icon(Icons.menu_book_outlined, color: AppColors.primaryLight),
      title: AppText(discipline.name,
          style: const TextStyle(
              fontWeight: FontWeight.w700, color: Colors.white)),
      subtitle: AppText(
        area == null ? projects : '${tr(area)} · $projects',
        style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
      ),
      trailing: discipline.projectsCount == 0
          ? AdminActionButton(
              label: 'Apagar', isDanger: true, onPressed: onDelete)
          : null,
    );
  }
}

class AdminEmptyNote extends StatelessWidget {
  const AdminEmptyNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return AppText(text,
        style: const TextStyle(fontSize: 14, color: AppColors.textMuted));
  }
}
