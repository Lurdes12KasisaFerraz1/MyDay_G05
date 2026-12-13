import 'package:flutter/material.dart';

import '../controllers/diary_controller.dart';
import '../utils/app_colors.dart';
import '../utils/app_routes.dart';
import '../utils/date_formatter.dart';
import '../widgets/app_background.dart';
import '../widgets/app_text.dart';
import '../widgets/calendar_widgets.dart';
import '../widgets/entry_card.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/screen_title.dart';
import '../widgets/section_header.dart';

/// Calendário dos registos, com a sequência de dias seguidos e as recompensas.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.diaryController});

  final DiaryController diaryController;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDay = DateTime.now();

  void _changeMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  @override
  Widget build(BuildContext context) {
    final diary = widget.diaryController;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: diary,
            builder: (context, _) {
              final dayEntries = diary.entriesOn(_selectedDay);

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Row(
                    children: [
                      RoundIconButton(
                        icon: Icons.chevron_left_rounded,
                        tooltip: 'Voltar',
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(child: ScreenTitle('Calendário')),
                    ],
                  ),
                  const SizedBox(height: 18),
                  StreakHero(
                    currentStreak: diary.currentStreak,
                    bestStreak: diary.bestStreak,
                    nextReward: diary.nextReward,
                  ),
                  const SizedBox(height: 16),
                  MonthCalendar(
                    month: _month,
                    selectedDay: _selectedDay,
                    activeDays: diary.activeDays,
                    onPrevious: () => _changeMonth(-1),
                    onNext: () => _changeMonth(1),
                    onDaySelected: (day) => setState(() => _selectedDay = day),
                  ),
                  const SizedBox(height: 22),
                  const SectionHeader(title: 'Recompensas'),
                  const SizedBox(height: 12),
                  RewardsGrid(bestStreak: diary.bestStreak),
                  const SizedBox(height: 22),
                  SectionHeader(
                    title: DateFormatter.longDate(_selectedDay),
                    counter: dayEntries.length == 1
                        ? '1 registo'
                        : '${dayEntries.length} registos',
                  ),
                  const SizedBox(height: 12),
                  if (dayEntries.isEmpty)
                    const AppText('Sem registos neste dia.',
                        style: TextStyle(color: AppColors.textMuted)),
                  for (final entry in dayEntries) ...[
                    EntryCard(
                      entry: entry,
                      onTap: () => Navigator.pushNamed(
                          context, AppRoutes.entryDetail,
                          arguments: entry),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
