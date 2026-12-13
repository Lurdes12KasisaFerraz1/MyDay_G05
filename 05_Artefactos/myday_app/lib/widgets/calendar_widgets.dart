import 'package:flutter/material.dart';

import '../controllers/diary_controller.dart';
import '../models/streak_reward.dart';
import '../utils/app_colors.dart';
import '../utils/app_theme.dart';
import '../utils/date_formatter.dart';
import '../utils/translations.dart';
import 'app_text.dart';

/// Partes do ecrã Calendário: sequência de dias, mês e recompensas.
class StreakHero extends StatelessWidget {
  const StreakHero(
      {super.key,
      required this.currentStreak,
      required this.bestStreak,
      required this.nextReward});

  final int currentStreak;
  final int bestStreak;
  final StreakReward? nextReward;

  @override
  Widget build(BuildContext context) {
    final reward = nextReward;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppColors.primaryGlow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.local_fire_department_rounded,
                  color: AppColors.gold, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      currentStreak == 1
                          ? '1 dia seguido'
                          : '$currentStreak dias seguidos',
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white),
                    ),
                    AppText(
                      'Melhor sequência: $bestStreak dias',
                      style: const TextStyle(
                          fontSize: 13, color: Color(0xE6FFFFFF)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (reward == null)
            const AppText(
              'Desbloqueaste todas as recompensas. És uma lenda!',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white),
            )
          else ...[
            AppText(
              tr('Faltam {} dias para «{}»',
                  [reward.days - currentStreak, tr(reward.title)]),
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: currentStreak / reward.days,
                minHeight: 8,
                backgroundColor: const Color(0x40FFFFFF),
                color: AppColors.gold,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class MonthCalendar extends StatelessWidget {
  const MonthCalendar({
    super.key,
    required this.month,
    required this.selectedDay,
    required this.activeDays,
    required this.onPrevious,
    required this.onNext,
    required this.onDaySelected,
  });

  final DateTime month;
  final DateTime selectedDay;
  final Set<DateTime> activeDays;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<DateTime> onDaySelected;

  static const List<String> _weekdays = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];
  static const List<String> _englishWeekdays = [
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
    'S'
  ];

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    // Espaços vazios antes do dia 1, com a semana a começar à segunda-feira.
    final leadingBlanks = DateTime(month.year, month.month).weekday - 1;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
      decoration: AppTheme.card(radius: 22),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: tr('Mês anterior'),
                onPressed: onPrevious,
                icon:
                    const Icon(Icons.chevron_left_rounded, color: Colors.white),
              ),
              Expanded(
                child: AppText(
                  DateFormatter.monthYear(month),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: tr('Mês seguinte'),
                onPressed: onNext,
                icon: const Icon(Icons.chevron_right_rounded,
                    color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final weekday
                  in AppStrings.isEnglish ? _englishWeekdays : _weekdays)
                Expanded(
                  child: AppText(
                    weekday,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSubtle),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (var i = 0; i < leadingBlanks; i++) const SizedBox.shrink(),
              for (var day = 1; day <= daysInMonth; day++)
                DayCell(
                  day: DateTime(month.year, month.month, day),
                  isActive: activeDays
                      .contains(DateTime(month.year, month.month, day)),
                  isSelected: DateFormatter.isSameDay(
                      selectedDay, DateTime(month.year, month.month, day)),
                  onTap: onDaySelected,
                ),
            ],
          ),
          const SizedBox(height: 6),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.local_fire_department_rounded,
                  size: 14, color: AppColors.gold),
              SizedBox(width: 4),
              AppText('Dia com registo',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ],
          ),
        ],
      ),
    );
  }
}

class DayCell extends StatelessWidget {
  const DayCell(
      {super.key,
      required this.day,
      required this.isActive,
      required this.isSelected,
      required this.onTap});

  final DateTime day;
  final bool isActive;
  final bool isSelected;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final isToday = DateFormatter.isSameDay(day, DateTime.now());

    return Padding(
      padding: const EdgeInsets.all(3),
      child: Material(
        color: isSelected
            ? Colors.white
            : isActive
                ? const Color(0x33F2B33D)
                : Colors.transparent,
        shape: CircleBorder(
          side: isToday && !isSelected
              ? const BorderSide(color: AppColors.primaryLight, width: 1.5)
              : BorderSide.none,
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => onTap(day),
          child: Stack(
            alignment: Alignment.center,
            children: [
              AppText(
                '${day.day}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight:
                      isActive || isToday ? FontWeight.w800 : FontWeight.w500,
                  color: isSelected
                      ? AppColors.background
                      : (isActive ? Colors.white : AppColors.textSecondary),
                ),
              ),
              if (isActive)
                const Positioned(
                  bottom: 2,
                  child: Icon(Icons.local_fire_department_rounded,
                      size: 10, color: AppColors.gold),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class RewardsGrid extends StatelessWidget {
  const RewardsGrid({super.key, required this.bestStreak});

  final int bestStreak;

  static const List<IconData> _icons = [
    Icons.bolt_rounded,
    Icons.local_fire_department_rounded,
    Icons.whatshot_rounded,
    Icons.workspace_premium_rounded,
    Icons.rocket_launch_rounded,
    Icons.emoji_events_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    const rewards = DiaryController.rewards;

    return GridView.count(
      crossAxisCount: 3,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 0.9,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (var i = 0; i < rewards.length; i++)
          RewardBadge(
            reward: rewards[i],
            icon: _icons[i % _icons.length],
            unlocked: bestStreak >= rewards[i].days,
          ),
      ],
    );
  }
}

class RewardBadge extends StatelessWidget {
  const RewardBadge(
      {super.key,
      required this.reward,
      required this.icon,
      required this.unlocked});

  final StreakReward reward;
  final IconData icon;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color:
                unlocked ? const Color(0x80F2B33D) : AppColors.surfaceBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor:
                unlocked ? const Color(0x33F2B33D) : AppColors.glass,
            child: Icon(
              unlocked ? icon : Icons.lock_outline_rounded,
              color: unlocked ? AppColors.gold : AppColors.textSubtle,
            ),
          ),
          const SizedBox(height: 8),
          AppText(
            reward.title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: unlocked ? Colors.white : AppColors.textMuted,
            ),
          ),
          AppText(reward.description,
              style:
                  const TextStyle(fontSize: 11, color: AppColors.textSubtle)),
        ],
      ),
    );
  }
}
