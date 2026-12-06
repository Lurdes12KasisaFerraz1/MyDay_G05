import 'package:flutter/material.dart';

import '../../controllers/admin_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../models/challenge.dart';
import '../../models/enums.dart';
import '../../models/user.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_exception.dart';
import '../../utils/app_routes.dart';
import '../../utils/date_formatter.dart';
import '../../utils/messages.dart';
import '../widgets/app_background.dart';
import '../widgets/gradient_button.dart';
import '../widgets/person_avatar.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/section_header.dart';
import '../widgets/status_views.dart';

/// Ecrã de administração (ecrã 12 do mockup): totais, contas bloqueadas,
/// desafios e utilizadores recentes, tudo da base de dados.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key, required this.adminController, required this.authController});

  final AdminController adminController;
  final AuthController authController;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  bool _showAllUsers = false;

  @override
  void initState() {
    super.initState();
    widget.adminController.load();
  }

  Future<void> _unlock(User user) async {
    try {
      await widget.adminController.unlockUser(user);
      if (mounted) showMessage(context, 'A conta de ${user.firstName} foi desbloqueada.');
    } on AppException catch (error) {
      if (mounted) showErrorAlert(context, error);
    }
  }

  Future<void> _newChallenge() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _NewChallengeSheet(adminController: widget.adminController),
    );
    if (created == true && mounted) showMessage(context, 'Desafio criado.');
  }

  void _logout() {
    widget.adminController.clear();
    widget.authController.logout();
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.welcome, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final admin = widget.authController.currentUser;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: widget.adminController,
            builder: (context, _) {
              final controller = widget.adminController;
              final header = _Header(adminName: admin?.name ?? 'Administrador', onBack: () => Navigator.pop(context));

              if (controller.status == LoadStatus.loading || controller.status == LoadStatus.idle) {
                return Column(children: [header, const Expanded(child: LoadingView())]);
              }
              if (controller.status == LoadStatus.error) {
                return Column(
                  children: [
                    header,
                    Expanded(
                      child: ErrorView(message: controller.errorMessage ?? 'Erro', onRetry: controller.load),
                    ),
                  ],
                );
              }

              final summary = controller.summary;
              final locked = controller.lockedUsers;
              final recent = controller.recentUsers;
              final shownUsers = _showAllUsers ? recent : recent.take(3).toList();

              return RefreshIndicator(
                onRefresh: controller.load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: [
                    header,
                    if (summary != null)
                      Row(
                        children: [
                          _StatTile(value: summary.users, label: 'utilizadores'),
                          const SizedBox(width: 10),
                          _StatTile(value: summary.projects, label: 'projetos'),
                          const SizedBox(width: 10),
                          _StatTile(value: summary.entries, label: 'notas'),
                        ],
                      ),
                    const SizedBox(height: 22),
                    SectionHeader(title: 'Contas bloqueadas', counter: '${locked.length}'),
                    const SizedBox(height: 10),
                    if (locked.isEmpty)
                      const _EmptyNote('Nenhuma conta bloqueada.')
                    else
                      _Card(
                        children: [
                          for (final user in locked)
                            _UserTile(
                              user: user,
                              subtitle: '${AuthController.maxLoginAttempts} tentativas falhadas · ${user.course}',
                              trailing: TextButton(
                                onPressed: () => _unlock(user),
                                child: const Text(
                                  'Desbloquear',
                                  style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.link),
                                ),
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: 22),
                    SectionHeader(title: 'Desafios', actionLabel: 'Novo', onAction: _newChallenge),
                    const SizedBox(height: 10),
                    if (controller.challenges.isEmpty) const _EmptyNote('Ainda não há desafios.'),
                    for (final challenge in controller.challenges) ...[
                      _ChallengeCard(challenge: challenge),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 12),
                    SectionHeader(
                      title: 'Utilizadores recentes',
                      actionLabel: _showAllUsers ? 'Ver menos' : 'Ver todos',
                      onAction: () => setState(() => _showAllUsers = !_showAllUsers),
                    ),
                    const SizedBox(height: 10),
                    _Card(
                      children: [
                        for (final user in shownUsers)
                          _UserTile(
                            user: user,
                            subtitle: [
                              user.course,
                              if (user.createdAt != null) 'desde ${DateFormatter.dayMonth(user.createdAt!)}',
                            ].join(' · '),
                            trailing: user.isAdmin
                                ? const Icon(Icons.admin_panel_settings_outlined, color: AppColors.gold)
                                : null,
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: TextButton.icon(
                        onPressed: _logout,
                        icon: const Icon(Icons.logout_rounded, color: AppColors.textMuted, size: 18),
                        label: const Text(
                          'Terminar sessão',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textMuted),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.adminName, required this.onBack});

  final String adminName;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 18),
      child: Row(
        children: [
          RoundIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Voltar ao Perfil', onPressed: onBack),
          const SizedBox(width: 12),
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
                const SizedBox(height: 4),
                Text('Administração', style: Theme.of(context).textTheme.headlineMedium),
                Text('$adminName · gestão da app', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.surfaceBorder),
        ),
        child: Column(
          children: [
            Text('$value', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: Column(children: children),
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({required this.user, required this.subtitle, this.trailing});

  final User user;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: PersonAvatar.user(user),
      title: Text(user.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
      trailing: trailing,
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({required this.challenge});

  final Challenge challenge;

  @override
  Widget build(BuildContext context) {
    final isActive = challenge.status == ChallengeStatus.active;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isActive ? AppColors.primary : AppColors.surfaceBorder),
      ),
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
                  '${DateFormatter.range(challenge.start, challenge.end)} · criado por ${challenge.creator}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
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

class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontSize: 14, color: AppColors.textMuted));
  }
}

/// Formulário curto para criar um desafio (POST /desafios).
class _NewChallengeSheet extends StatefulWidget {
  const _NewChallengeSheet({required this.adminController});

  final AdminController adminController;

  @override
  State<_NewChallengeSheet> createState() => _NewChallengeSheetState();
}

class _NewChallengeSheetState extends State<_NewChallengeSheet> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  late DateTimeRange _dates = () {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    return DateTimeRange(start: start, end: start.add(const Duration(days: 7)));
  }();
  bool _isSaving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
      initialDateRange: _dates,
    );
    if (picked != null) setState(() => _dates = picked);
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await widget.adminController.createChallenge(
        title: _titleController.text,
        description: _descriptionController.text,
        start: _dates.start,
        end: _dates.end,
      );
      if (mounted) Navigator.pop(context, true);
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _isSaving = false);
        showErrorAlert(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Novo desafio', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          TextField(
            controller: _titleController,
            maxLength: 150,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(labelText: 'Título *', hintText: 'Ex.: Janeiro de revisões'),
          ),
          TextField(
            controller: _descriptionController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(labelText: 'Descrição', hintText: 'Ex.: Registar uma nota por dia'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickDates,
            icon: const Icon(Icons.date_range_rounded),
            label: Text(DateFormatter.range(_dates.start, _dates.end)),
          ),
          const SizedBox(height: 16),
          GradientButton(label: 'Criar desafio', isLoading: _isSaving, onPressed: _save),
        ],
      ),
    );
  }
}
