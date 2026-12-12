import 'package:flutter/material.dart';

import '../models/challenge.dart';
import '../models/follower_stats.dart';
import '../models/user.dart';
import '../utils/app_colors.dart';
import '../utils/app_images.dart';
import '../utils/app_theme.dart';
import '../utils/date_formatter.dart';
import 'person_avatar.dart';
import 'round_icon_button.dart';

/// Partes do ecrã de Administração: cabeçalho, totais, contas e desafios.
class AdminHeader extends StatelessWidget {
  const AdminHeader({super.key, required this.adminName, required this.onLanguage, required this.onLogout});

  final String adminName;
  final VoidCallback onLanguage;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                  decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(999)),
                  child: const Text(
                    'Admin',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF3D2800)),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Image.asset(AppImages.logoIcon, height: 30),
                    const SizedBox(width: 10),
                    Flexible(child: Text('Administração', style: Theme.of(context).textTheme.headlineMedium)),
                  ],
                ),
                Text('$adminName · gestão da app', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          RoundIconButton(icon: Icons.language_rounded, tooltip: 'Língua', onPressed: onLanguage),
          const SizedBox(width: 8),
          RoundIconButton(icon: Icons.logout_rounded, tooltip: 'Terminar sessão', onPressed: onLogout),
        ],
      ),
    );
  }
}

class AdminStatTile extends StatelessWidget {
  const AdminStatTile({super.key, required this.value, required this.label, required this.icon});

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
            Text('$value', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

/// Estatística dos seguidores: tabela de frequências e medidas (média,
/// mediana, moda, variância, desvio-padrão, quartis e valores atípicos).
class AdminFollowerStatsCard extends StatelessWidget {
  const AdminFollowerStatsCard({super.key, required this.stats});

  final FollowerStats stats;

  /// Número com duas casas decimais e vírgula (1,69); os inteiros ficam sem casas (1).
  static String formatNumber(double number) {
    if (number == number.roundToDouble()) return number.toStringAsFixed(0);
    return number.toStringAsFixed(2).replaceAll('.', ',');
  }

  static String formatPercent(double fraction) {
    return '${(fraction * 100).toStringAsFixed(1).replaceAll('.', ',')} %';
  }

  @override
  Widget build(BuildContext context) {
    const headerStyle = TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white);
    const cellStyle = TextStyle(fontSize: 13, color: AppColors.textMuted);

    Widget cell(String text, TextStyle style) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Text(text, style: style),
      );
    }

    final quartiles = stats.quartiles.map(formatNumber).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Número de seguidores por estudante (x)',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 12),
          Table(
            border: TableBorder.all(color: AppColors.surfaceBorder),
            children: [
              TableRow(
                children: [
                  cell('x', headerStyle),
                  cell('nᵢ', headerStyle),
                  cell('fᵢ', headerStyle),
                  cell('Nᵢ', headerStyle),
                ],
              ),
              for (final row in stats.rows)
                TableRow(
                  children: [
                    cell('${row.value}', cellStyle),
                    cell('${row.absolute}', cellStyle),
                    cell(formatPercent(row.relative), cellStyle),
                    cell('${row.cumulative}', cellStyle),
                  ],
                ),
              TableRow(
                children: [
                  cell('Total', headerStyle),
                  cell('${stats.total}', headerStyle),
                  cell('100 %', headerStyle),
                  cell('', headerStyle),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Measure(label: 'Média', value: formatNumber(stats.mean)),
          _Measure(label: 'Mediana', value: formatNumber(stats.median)),
          _Measure(label: 'Moda', value: '${stats.mode}'),
          _Measure(label: 'Variância', value: formatNumber(stats.variance)),
          _Measure(label: 'Desvio-padrão', value: formatNumber(stats.standardDeviation)),
          _Measure(label: 'Quartis', value: 'Q1 = ${quartiles[0]} · Q2 = ${quartiles[1]} · Q3 = ${quartiles[2]}'),
          _Measure(
            label: 'Valores atípicos',
            value: stats.outliers.isEmpty ? 'nenhum' : stats.outliers.join(', '),
          ),
        ],
      ),
    );
  }
}

/// Uma medida estatística: o nome à esquerda e o valor à direita.
class _Measure extends StatelessWidget {
  const _Measure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// Botão pequeno das listas (Desbloquear, Bloquear, Remover).
class AdminActionButton extends StatelessWidget {
  const AdminActionButton({super.key, required this.label, required this.onPressed, this.isDanger = false});

  final String label;
  final VoidCallback onPressed;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      child: Text(
        label,
        style: TextStyle(fontWeight: FontWeight.w700, color: isDanger ? AppColors.error : AppColors.link),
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
  const AdminUserTile({super.key, required this.user, required this.subtitle, this.title, this.trailing});

  final User user;

  /// Por omissão, o nome da pessoa.
  final String? title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: PersonAvatar.user(user),
      title: Text(
        title ?? user.name,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
      ),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
      trailing: trailing,
    );
  }
}

class AdminChallengeCard extends StatelessWidget {
  const AdminChallengeCard({super.key, required this.challenge, required this.onChangeStatus});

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
    final participants = challenge.participants == 1 ? '1 participante' : '${challenge.participants} participantes';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.card(radius: 18, borderColor: isActive ? AppColors.primary : AppColors.surfaceBorder),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  challenge.title,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
                ),
                if (challenge.description.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(challenge.description, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                ],
                const SizedBox(height: 6),
                Text(
                  '${DateFormatter.range(challenge.start, challenge.end)} · $participants',
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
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
            child: Text(
              challenge.status.label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class AdminEmptyNote extends StatelessWidget {
  const AdminEmptyNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontSize: 14, color: AppColors.textMuted));
  }
}
