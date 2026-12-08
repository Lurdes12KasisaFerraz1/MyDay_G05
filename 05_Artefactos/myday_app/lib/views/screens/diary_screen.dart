import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/diary_controller.dart';
import '../../controllers/notification_controller.dart';
import '../../models/entry.dart';
import '../../models/enums.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_images.dart';
import '../../utils/app_routes.dart';
import '../../utils/date_formatter.dart';
import '../widgets/entry_card.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/section_header.dart';
import '../widgets/status_views.dart';
import '../widgets/streak_card.dart';

class DiaryScreen extends StatelessWidget {
  const DiaryScreen({
    super.key,
    required this.diaryController,
    required this.authController,
    required this.notificationController,
  });

  final DiaryController diaryController;
  final AuthController authController;
  final NotificationController notificationController;

  void _openEntry(BuildContext context, Entry entry) {
    Navigator.pushNamed(context, AppRoutes.entryDetail, arguments: entry);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: diaryController,
      builder: (context, _) {
        final user = authController.currentUser;

        // Puxar a lista para baixo volta a pedir as notas à API.
        return RefreshIndicator(
          onRefresh: diaryController.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              _Header(
                firstName: user?.firstName ?? 'estudante',
                notificationController: notificationController,
              ),
              const SizedBox(height: 18),
              if (user?.isGuest ?? false)
                const _GuestBanner()
              else
                StreakCard(
                  streakDays: diaryController.currentStreak,
                  onTap: () => Navigator.pushNamed(context, AppRoutes.calendar),
                  entriesThisMonth: diaryController.entriesThisMonth,
                  weekActivity: diaryController.weekActivity,
                ),
              const SizedBox(height: 16),
              const _ViewSelector(),
              const SizedBox(height: 20),
              ..._entriesSection(context),
            ],
          ),
        );
      },
    );
  }

  /// Os quatro estados da lista: a carregar, erro, vazio e com registos.
  List<Widget> _entriesSection(BuildContext context) {
    final entries = diaryController.entries;
    final status = diaryController.status;

    if (entries.isEmpty && (status == LoadStatus.idle || status == LoadStatus.loading)) {
      return const [LoadingView(message: 'A carregar os teus registos…')];
    }
    if (entries.isEmpty && status == LoadStatus.error) {
      return [
        ErrorView(
          message: diaryController.errorMessage ?? 'Não foi possível carregar os registos.',
          onRetry: diaryController.load,
        ),
      ];
    }
    if (entries.isEmpty) return const [_EmptyDiary()];

    return [
      // Se uma atualização falhar, os registos já carregados continuam visíveis.
      if (status == LoadStatus.error)
        ErrorView(
          message: diaryController.errorMessage ?? 'Não foi possível atualizar.',
          onRetry: diaryController.load,
        ),
      for (final day in _groupByDay(entries)) ...[
        SectionHeader(title: _dayTitle(day.first.createdAt), counter: _countLabel(day.length)),
        const SizedBox(height: 12),
        for (final entry in day) ...[
          EntryCard(entry: entry, onTap: () => _openEntry(context, entry)),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 8),
      ],
    ];
  }

  /// Registos agrupados por dia, do mais recente para o mais antigo.
  List<List<Entry>> _groupByDay(List<Entry> entries) {
    final sorted = [...entries]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final groups = <List<Entry>>[];
    for (final entry in sorted) {
      if (groups.isNotEmpty && DateFormatter.isSameDay(groups.last.first.createdAt, entry.createdAt)) {
        groups.last.add(entry);
      } else {
        groups.add([entry]);
      }
    }
    return groups;
  }

  String _dayTitle(DateTime date) {
    final now = DateTime.now();
    if (DateFormatter.isSameDay(date, now)) return 'Hoje';
    if (DateFormatter.isSameDay(date, DateTime(now.year, now.month, now.day - 1))) return 'Ontem';
    return DateFormatter.dayOfMonth(date);
  }

  String _countLabel(int count) => count == 1 ? '1 registo' : '$count registos';
}

class _Header extends StatelessWidget {
  const _Header({required this.firstName, required this.notificationController});

  final String firstName;
  final NotificationController notificationController;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Como no mockup, o logótipo do MyDay abre o Diário.
        Image.asset(AppImages.logoIcon, height: 30, semanticLabel: 'MyDay'),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                DateFormatter.longDate(DateTime.now()),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textMuted),
              ),
              Text(
                'Olá, $firstName',
                style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: Colors.white),
              ),
            ],
          ),
        ),
        RoundIconButton(
          icon: Icons.search_rounded,
          tooltip: 'Pesquisar',
          onPressed: () => Navigator.pushNamed(context, AppRoutes.search),
        ),
        const SizedBox(width: 8),
        // O ponto azul só aparece quando há notificações por ler.
        ListenableBuilder(
          listenable: notificationController,
          builder: (context, _) => RoundIconButton(
            icon: Icons.notifications_none_rounded,
            tooltip: 'Notificações',
            showBadge: notificationController.unreadCount > 0,
            onPressed: () => Navigator.pushNamed(context, AppRoutes.notifications),
          ),
        ),
      ],
    );
  }
}

/// A lista é a vista atual; o mapa e o calendário abrem em ecrã próprio.
class _ViewSelector extends StatelessWidget {
  const _ViewSelector();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const _ViewOption(icon: Icons.format_list_bulleted_rounded, label: 'Lista', isSelected: true),
          _ViewOption(
            icon: Icons.map_outlined,
            label: 'Mapa',
            onTap: () => Navigator.pushNamed(context, AppRoutes.map),
          ),
          _ViewOption(
            icon: Icons.calendar_today_outlined,
            label: 'Calendário',
            onTap: () => Navigator.pushNamed(context, AppRoutes.calendar),
          ),
        ],
      ),
    );
  }
}

class _ViewOption extends StatelessWidget {
  const _ViewOption({required this.icon, required this.label, this.isSelected = false, this.onTap});

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? Colors.white : AppColors.textMuted;

    return Expanded(
      child: Material(
        // Como no mockup: a vista escolhida fica num botão cinzento.
        color: isSelected ? const Color(0x24FFFFFF) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(fontSize: 15, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500, color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Mostrado ao convidado no lugar da sequência de dias.
class _GuestBanner extends StatelessWidget {
  const _GuestBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppColors.primaryGlow,
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Estás a explorar como convidado',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
                ),
                SizedBox(height: 4),
                Text(
                  'Cria conta para guardar os teus registos.',
                  style: TextStyle(fontSize: 13, color: Color(0xD9FFFFFF)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: () => Navigator.pushNamed(context, AppRoutes.signup),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
            child: const Text('Criar conta'),
          ),
        ],
      ),
    );
  }
}

class _EmptyDiary extends StatelessWidget {
  const _EmptyDiary();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: const Text(
        'Ainda não tens registos. Carrega no + para guardar o que aprendeste.',
        style: TextStyle(fontSize: 14, height: 1.45, color: AppColors.textSecondary),
      ),
    );
  }
}
