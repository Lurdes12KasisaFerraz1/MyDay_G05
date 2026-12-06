import 'package:flutter/material.dart';

import '../../controllers/admin_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../models/challenge.dart';
import '../../models/enums.dart';
import '../../models/post.dart';
import '../../models/user.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_exception.dart';
import '../../utils/app_images.dart';
import '../../utils/app_routes.dart';
import '../../utils/date_formatter.dart';
import '../../utils/messages.dart';
import '../widgets/app_background.dart';
import '../widgets/gradient_button.dart';
import '../widgets/person_avatar.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/section_header.dart';
import '../widgets/status_views.dart';

/// Área do administrador (ecrã 12 do mockup). O administrador entra
/// diretamente aqui: não tem diário nem projetos, só gere a app — contas,
/// desafios e publicações.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key, required this.adminController, required this.authController});

  final AdminController adminController;
  final AuthController authController;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  static const int _preview = 4;

  bool _showAllUsers = false;
  bool _showAllPosts = false;

  AdminController get _admin => widget.adminController;

  @override
  void initState() {
    super.initState();
    _admin.load();
  }

  /// Corre uma ação e mostra a mensagem de sucesso ou o erro.
  Future<void> _run(Future<void> Function() action, String success) async {
    try {
      await action();
      if (mounted) showMessage(context, success);
    } on AppException catch (error) {
      if (mounted) await showErrorAlert(context, error);
    }
  }

  Future<bool> _confirm({required String title, required String message, required String action}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(action, style: const TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _unlock(User user) =>
      _run(() => _admin.unlockUser(user), 'A conta de ${user.firstName} foi desbloqueada.');

  Future<void> _block(User user) async {
    final ok = await _confirm(
      title: 'Bloquear ${user.firstName}?',
      message: '${user.name} deixa de conseguir entrar até desbloqueares a conta.',
      action: 'Bloquear',
    );
    if (ok) await _run(() => _admin.blockUser(user), 'A conta de ${user.firstName} foi bloqueada.');
  }

  Future<void> _removePost(Post post) async {
    final ok = await _confirm(
      title: 'Remover publicação?',
      message: '«${post.title}» de ${post.author.name} é apagada com os comentários. Não é possível desfazer.',
      action: 'Remover',
    );
    if (ok) await _run(() => _admin.removePost(post), 'Publicação removida.');
  }

  Future<void> _newChallenge() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _NewChallengeSheet(adminController: _admin),
    );
    if (created == true && mounted) showMessage(context, 'Desafio lançado.');
  }

  void _logout() {
    _admin.clear();
    widget.authController.logout();
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.welcome, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final adminUser = widget.authController.currentUser;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: _admin,
            builder: (context, _) {
              final header = _Header(
                adminName: adminUser?.name ?? 'Administrador',
                onLanguage: () => Navigator.pushNamed(context, AppRoutes.language),
                onLogout: _logout,
              );

              if (_admin.status == LoadStatus.loading || _admin.status == LoadStatus.idle) {
                return Column(children: [header, const Expanded(child: LoadingView())]);
              }
              if (_admin.status == LoadStatus.error) {
                return Column(
                  children: [
                    header,
                    Expanded(child: ErrorView(message: _admin.errorMessage ?? 'Erro', onRetry: _admin.load)),
                  ],
                );
              }

              final summary = _admin.summary;
              final locked = _admin.lockedUsers;
              final users = _admin.filteredUsers;
              final shownUsers = _showAllUsers ? users : users.take(_preview).toList();
              final posts = _admin.posts;
              final shownPosts = _showAllPosts ? posts : posts.take(3).toList();

              return RefreshIndicator(
                onRefresh: _admin.load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: [
                    header,
                    if (summary != null)
                      Row(
                        children: [
                          _StatTile(value: summary.users, label: 'utilizadores', icon: Icons.group_outlined),
                          const SizedBox(width: 10),
                          _StatTile(value: summary.projects, label: 'projetos', icon: Icons.folder_outlined),
                          const SizedBox(width: 10),
                          _StatTile(value: summary.entries, label: 'notas', icon: Icons.description_outlined),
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
                              trailing: _ActionButton(label: 'Desbloquear', onPressed: () => _unlock(user)),
                            ),
                        ],
                      ),
                    const SizedBox(height: 22),
                    SectionHeader(title: 'Desafios', actionLabel: 'Novo', onAction: _newChallenge),
                    const SizedBox(height: 10),
                    if (_admin.challenges.isEmpty) const _EmptyNote('Ainda não há desafios.'),
                    for (final challenge in _admin.challenges) ...[
                      _ChallengeCard(challenge: challenge),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 12),
                    SectionHeader(
                      title: 'Contas',
                      counter: '${_admin.users.length}',
                      actionLabel: users.length > _preview ? (_showAllUsers ? 'Ver menos' : 'Ver todas') : null,
                      onAction: () => setState(() => _showAllUsers = !_showAllUsers),
                    ),
                    const SizedBox(height: 10),
                    _SearchField(onChanged: _admin.search),
                    const SizedBox(height: 10),
                    if (users.isEmpty)
                      const _EmptyNote('Nenhuma conta encontrada.')
                    else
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
                                  : _admin.isLocked(user)
                                      ? _ActionButton(label: 'Desbloquear', onPressed: () => _unlock(user))
                                      : _ActionButton(
                                          label: 'Bloquear',
                                          isDanger: true,
                                          onPressed: () => _block(user),
                                        ),
                            ),
                        ],
                      ),
                    const SizedBox(height: 22),
                    SectionHeader(
                      title: 'Publicações recentes',
                      actionLabel: posts.length > 3 ? (_showAllPosts ? 'Ver menos' : 'Ver todas') : null,
                      onAction: () => setState(() => _showAllPosts = !_showAllPosts),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Remove o que não cumpre as regras da comunidade.',
                      style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 10),
                    if (posts.isEmpty)
                      const _EmptyNote('Não há publicações.')
                    else
                      _Card(
                        children: [
                          for (final post in shownPosts)
                            _UserTile(
                              user: post.author,
                              title: post.title,
                              subtitle:
                                  '${post.author.name} · ${post.visibility.label} · ${DateFormatter.timeAgo(post.createdAt)}',
                              trailing: _ActionButton(
                                label: 'Remover',
                                isDanger: true,
                                onPressed: () => _removePost(post),
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: 24),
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
  const _Header({required this.adminName, required this.onLanguage, required this.onLogout});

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

class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label, required this.icon});

  final int value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.surfaceBorder),
        ),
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

/// Botão pequeno das listas (Desbloquear, Bloquear, Remover).
class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.label, required this.onPressed, this.isDanger = false});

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

class _SearchField extends StatelessWidget {
  const _SearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: 'Pesquisar por nome, email ou curso',
        hintStyle: const TextStyle(color: AppColors.textSubtle),
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textSubtle),
        filled: true,
        fillColor: AppColors.glass,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.glassBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.glassBorder),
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
  const _UserTile({required this.user, required this.subtitle, this.title, this.trailing});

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

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({required this.challenge});

  final Challenge challenge;

  @override
  Widget build(BuildContext context) {
    final isActive = challenge.status == ChallengeStatus.active;
    final participants = challenge.participants == 1 ? '1 participante' : '${challenge.participants} participantes';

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
                  '${DateFormatter.range(challenge.start, challenge.end)} · $participants',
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
          GradientButton(label: 'Lançar desafio', isLoading: _isSaving, onPressed: _save),
        ],
      ),
    );
  }
}
