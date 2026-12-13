import 'package:flutter/material.dart';

import '../controllers/admin_controller.dart';
import '../controllers/auth_controller.dart';
import '../controllers/load_status.dart';
import '../models/challenge.dart';
import '../models/discipline.dart';
import '../models/post.dart';
import '../models/user.dart';
import '../utils/app_colors.dart';
import '../utils/app_exception.dart';
import '../utils/app_routes.dart';
import '../utils/date_formatter.dart';
import '../utils/messages.dart';
import '../utils/translations.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/app_background.dart';
import '../widgets/app_text.dart';
import '../widgets/editable_avatar.dart';
import '../widgets/follower_stats_card.dart';
import '../widgets/new_challenge_sheet.dart';
import '../widgets/new_discipline_sheet.dart';
import '../widgets/search_field.dart';
import '../widgets/section_header.dart';
import '../widgets/status_views.dart';

/// Área do administrador (ecrã 12 do mockup). O administrador entra
/// diretamente aqui: não tem diário nem projetos, só gere a app — contas,
/// desafios e publicações.
class AdminScreen extends StatefulWidget {
  const AdminScreen(
      {super.key, required this.adminController, required this.authController});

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

  Future<bool> _confirm(
      {required String title,
      required String message,
      required String action}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: AppText(title),
        content: AppText(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const AppText('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child:
                AppText(action, style: const TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _unlock(User user) => _run(() => _admin.unlockUser(user),
      tr('A conta de {} foi desbloqueada.', [user.firstName]));

  Future<void> _block(User user) async {
    final ok = await _confirm(
      title: tr('Bloquear {}?', [user.firstName]),
      message: tr('{} deixa de conseguir entrar até desbloqueares a conta.',
          [user.name]),
      action: 'Bloquear',
    );
    if (ok) {
      await _run(() => _admin.blockUser(user),
          tr('A conta de {} foi bloqueada.', [user.firstName]));
    }
  }

  Future<void> _removePost(Post post) async {
    final ok = await _confirm(
      title: 'Remover publicação?',
      message: tr(
          '«{}» de {} é apagada com os comentários. Não é possível desfazer.',
          [post.title, post.author.name]),
      action: 'Remover',
    );
    if (ok) await _run(() => _admin.removePost(post), 'Publicação removida.');
  }

  /// Muda o estado de um desafio, depois de o administrador confirmar.
  Future<void> _changeChallengeStatus(
      Challenge challenge, ChallengeStatus newStatus) async {
    final (title, message, action, success) =
        switch ((challenge.status, newStatus)) {
      (ChallengeStatus.scheduled, _) => (
          tr('Começar "{}" agora?', [challenge.title]),
          tr('O desafio passa a começar hoje e fica ativo até {}.',
              [DateFormatter.dayMonth(challenge.end)]),
          'Começar',
          'O desafio começou.',
        ),
      (ChallengeStatus.active, _) => (
          tr('Terminar "{}"?', [challenge.title]),
          'O desafio passa a ter terminado ontem e sai da Comunidade.',
          'Terminar',
          'O desafio terminou.',
        ),
      _ => (
          tr('Reabrir "{}"?', [challenge.title]),
          'O desafio volta a estar ativo durante mais 7 dias.',
          'Reabrir',
          'O desafio foi reaberto.',
        ),
    };
    final ok = await _confirm(title: title, message: message, action: action);
    if (ok) {
      await _run(
          () => _admin.changeChallengeStatus(challenge, newStatus), success);
    }
  }

  Future<void> _newDiscipline() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => NewDisciplineSheet(adminController: _admin),
    );
    if (created == true && mounted) showMessage(context, 'Disciplina criada.');
  }

  Future<void> _deleteDiscipline(Discipline discipline) async {
    final ok = await _confirm(
      title: tr('Apagar "{}"?', [discipline.name]),
      message:
          'A disciplina deixa de aparecer na lista quando se cria um projeto.',
      action: 'Apagar',
    );
    if (ok) {
      await _run(
          () => _admin.deleteDiscipline(discipline), 'Disciplina apagada.');
    }
  }

  Future<void> _newChallenge() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => NewChallengeSheet(adminController: _admin),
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
              final header = AdminHeader(
                adminName: adminUser?.name ?? 'Administrador',
                avatar: EditableAvatar(
                    authController: widget.authController, radius: 26),
                onLanguage: () =>
                    Navigator.pushNamed(context, AppRoutes.language),
                onLogout: _logout,
              );

              if (_admin.status == LoadStatus.loading ||
                  _admin.status == LoadStatus.idle) {
                return Column(
                    children: [header, const Expanded(child: LoadingView())]);
              }
              if (_admin.status == LoadStatus.error) {
                return Column(
                  children: [
                    header,
                    Expanded(
                        child: ErrorView(
                            message: _admin.errorMessage ?? 'Erro',
                            onRetry: _admin.load)),
                  ],
                );
              }

              final summary = _admin.summary;
              final locked = _admin.lockedUsers;
              final users = _admin.filteredUsers;
              final shownUsers =
                  _showAllUsers ? users : users.take(_preview).toList();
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
                          AdminStatTile(
                              value: summary.users,
                              label: 'utilizadores',
                              icon: Icons.group_outlined),
                          const SizedBox(width: 10),
                          AdminStatTile(
                              value: summary.projects,
                              label: 'projetos',
                              icon: Icons.folder_outlined),
                          const SizedBox(width: 10),
                          AdminStatTile(
                              value: summary.entries,
                              label: 'notas',
                              icon: Icons.description_outlined),
                        ],
                      ),
                    if (_admin.followerStats != null) ...[
                      const SizedBox(height: 22),
                      const SectionHeader(title: 'Estatística dos seguidores'),
                      const SizedBox(height: 10),
                      AdminFollowerStatsCard(stats: _admin.followerStats!),
                    ],
                    const SizedBox(height: 22),
                    SectionHeader(
                        title: 'Contas bloqueadas',
                        counter: '${locked.length}'),
                    const SizedBox(height: 10),
                    if (locked.isEmpty)
                      const AdminEmptyNote('Nenhuma conta bloqueada.')
                    else
                      AdminCard(
                        children: [
                          for (final user in locked)
                            AdminUserTile(
                              user: user,
                              subtitle: '${tr('{} tentativas falhadas', [
                                    AuthController.maxLoginAttempts
                                  ])} · ${user.course}',
                              trailing: AdminActionButton(
                                  label: 'Desbloquear',
                                  onPressed: () => _unlock(user)),
                            ),
                        ],
                      ),
                    const SizedBox(height: 22),
                    SectionHeader(
                        title: 'Desafios',
                        actionLabel: 'Novo',
                        onAction: _newChallenge),
                    const SizedBox(height: 10),
                    if (_admin.challenges.isEmpty)
                      const AdminEmptyNote('Ainda não há desafios.'),
                    for (final challenge in _admin.challenges) ...[
                      AdminChallengeCard(
                        challenge: challenge,
                        onChangeStatus: (newStatus) =>
                            _changeChallengeStatus(challenge, newStatus),
                      ),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 12),
                    SectionHeader(
                      title: 'Disciplinas',
                      counter: '${_admin.disciplines.length}',
                      actionLabel: 'Nova',
                      onAction: _newDiscipline,
                    ),
                    const SizedBox(height: 10),
                    if (_admin.disciplines.isEmpty)
                      const AdminEmptyNote('Ainda não há disciplinas.')
                    else
                      AdminCard(
                        children: [
                          for (final discipline in _admin.disciplines)
                            AdminDisciplineTile(
                                discipline: discipline,
                                onDelete: () => _deleteDiscipline(discipline)),
                        ],
                      ),
                    const SizedBox(height: 22),
                    SectionHeader(
                      title: 'Contas',
                      counter: '${_admin.users.length}',
                      actionLabel: users.length > _preview
                          ? (_showAllUsers ? 'Ver menos' : 'Ver todas')
                          : null,
                      onAction: () =>
                          setState(() => _showAllUsers = !_showAllUsers),
                    ),
                    const SizedBox(height: 10),
                    SearchField(
                        hint: 'Pesquisar por nome, email ou curso',
                        onChanged: _admin.search),
                    const SizedBox(height: 10),
                    if (users.isEmpty)
                      const AdminEmptyNote('Nenhuma conta encontrada.')
                    else
                      AdminCard(
                        children: [
                          for (final user in shownUsers)
                            AdminUserTile(
                              user: user,
                              subtitle: [
                                user.course,
                                if (user.createdAt != null)
                                  tr('desde {}', [
                                    DateFormatter.dayMonth(user.createdAt!)
                                  ]),
                              ].join(' · '),
                              trailing: user.isAdmin
                                  ? const Icon(
                                      Icons.admin_panel_settings_outlined,
                                      color: AppColors.gold)
                                  : _admin.isLocked(user)
                                      ? AdminActionButton(
                                          label: 'Desbloquear',
                                          onPressed: () => _unlock(user))
                                      : AdminActionButton(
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
                      actionLabel: posts.length > 3
                          ? (_showAllPosts ? 'Ver menos' : 'Ver todas')
                          : null,
                      onAction: () =>
                          setState(() => _showAllPosts = !_showAllPosts),
                    ),
                    const SizedBox(height: 4),
                    const AppText(
                      'Remove o que não cumpre as regras da comunidade.',
                      style:
                          TextStyle(fontSize: 13, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 10),
                    if (posts.isEmpty)
                      const AdminEmptyNote('Não há publicações.')
                    else
                      AdminCard(
                        children: [
                          for (final post in shownPosts)
                            AdminUserTile(
                              user: post.author,
                              title: post.title,
                              subtitle:
                                  '${post.author.name} · ${post.visibility.label} · ${DateFormatter.timeAgo(post.createdAt)}',
                              trailing: AdminActionButton(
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
                        icon: const Icon(Icons.logout_rounded,
                            color: AppColors.textMuted, size: 18),
                        label: const AppText(
                          'Terminar sessão',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMuted),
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
