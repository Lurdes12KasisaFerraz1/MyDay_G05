import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/message_controller.dart';
import '../controllers/project_controller.dart';
import '../models/study_group.dart';
import '../models/user.dart';
import '../utils/app_colors.dart';
import '../utils/app_exception.dart';
import '../utils/app_routes.dart';
import '../utils/app_theme.dart';
import '../utils/date_formatter.dart';
import '../utils/messages.dart';
import '../utils/translations.dart';
import '../widgets/app_background.dart';
import '../widgets/app_text.dart';
import '../widgets/gradient_button.dart';
import '../widgets/group_widgets.dart';
import '../widgets/guest_prompt.dart';
import '../widgets/person_avatar.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/section_header.dart';

class GroupDetailScreen extends StatelessWidget {
  const GroupDetailScreen({
    super.key,
    required this.group,
    required this.projectController,
    required this.authController,
    required this.messageController,
  });

  final StudyGroup group;
  final ProjectController projectController;
  final AuthController authController;
  final MessageController messageController;

  /// A versão mais recente do grupo (muda quando alguém entra ou sai).
  StudyGroup get _group => projectController.groupById(group.id) ?? group;

  Future<void> _join(BuildContext context) async {
    final user = authController.currentUser;
    if (user == null ||
        !await ensureAccount(context, authController, 'entrar num grupo')) {
      return;
    }
    if (!context.mounted) return;

    try {
      await projectController.joinGroup(_group, user);
      if (context.mounted) {
        showMessage(context, tr('Entraste no grupo {}.', [group.name]));
      }
    } on AppException catch (error) {
      if (context.mounted) await showErrorAlert(context, error);
    }
  }

  /// O dono escolhe uma pessoa da lista e junta-a ao grupo.
  Future<void> _addMember(BuildContext context) async {
    try {
      final people = await projectController.peopleOutside(_group);
      if (!context.mounted) return;
      final person = await showAddMemberSheet(context, people);
      if (person == null) return;
      await projectController.addMember(_group, person);
      if (context.mounted) {
        showMessage(context, tr('{} entrou no grupo.', [person.name]));
      }
    } on AppException catch (error) {
      if (context.mounted) await showErrorAlert(context, error);
    }
  }

  Future<void> _removeMember(BuildContext context, User person) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const AppText('Remover do grupo?'),
        content: AppText(tr(
            '{} deixa de ver a conversa e os registos partilhados do grupo.',
            [person.name])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const AppText('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const AppText('Remover',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await projectController.removeMember(_group, person);
      if (context.mounted) {
        showMessage(context, tr('{} saiu do grupo.', [person.name]));
      }
    } on AppException catch (error) {
      if (context.mounted) await showErrorAlert(context, error);
    }
  }

  Future<void> _leave(BuildContext context) async {
    final user = authController.currentUser;
    if (user == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const AppText('Sair do grupo?'),
        content: AppText(
            tr('Deixas de ver os registos partilhados em {}.', [group.name])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const AppText('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child:
                const AppText('Sair', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await projectController.leaveGroup(_group, user);
    } on AppException catch (error) {
      if (context.mounted) await showErrorAlert(context, error);
    }
  }

  /// O dono muda o nome e a descrição do grupo.
  Future<void> _edit(BuildContext context) async {
    final group = _group;
    final result = await showNewGroupSheet(context,
        name: group.name, description: group.description);
    if (result == null || !context.mounted) return;
    try {
      await projectController.updateGroup(group,
          name: result.name, description: result.description);
      if (context.mounted) showMessage(context, 'Grupo atualizado.');
    } on AppException catch (error) {
      if (context.mounted) await showErrorAlert(context, error);
    }
  }

  /// O dono apaga o grupo, depois de confirmar.
  Future<void> _delete(BuildContext context) async {
    final group = _group;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Apagar grupo?',
      message: tr(
          '«{}», a conversa e o lembrete deixam de existir para todos os membros. Não é possível desfazer.',
          [group.name]),
    );
    if (!confirmed || !context.mounted) return;
    try {
      await projectController.deleteGroup(group);
      if (!context.mounted) return;
      showMessage(context, 'Grupo apagado.');
      Navigator.pop(context);
    } on AppException catch (error) {
      if (context.mounted) await showErrorAlert(context, error);
    }
  }

  Future<void> _toggleReminder(BuildContext context) async {
    try {
      await projectController.toggleReminder(_group);
    } on AppException catch (error) {
      if (context.mounted) await showErrorAlert(context, error);
    }
  }

  Future<void> _openChat(BuildContext context, User contact) async {
    final hasAccount =
        await ensureAccount(context, authController, 'enviar mensagens');
    if (!hasAccount || !context.mounted) return;
    Navigator.pushNamed(context, AppRoutes.chat, arguments: contact);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable:
                Listenable.merge([projectController, messageController]),
            builder: (context, _) {
              final group = _group;
              final unread = messageController.groupUnread(group.id);
              final me = authController.currentUser;
              final isMember = me != null && group.hasMember(me);
              final isOwner = me != null && group.owner.isSamePerson(me);

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  Row(
                    children: [
                      RoundIconButton(
                        icon: Icons.chevron_left_rounded,
                        tooltip: 'Voltar',
                        onPressed: () => Navigator.pop(context),
                      ),
                      const Spacer(),
                      // Só o dono edita e apaga o grupo.
                      if (isOwner) ...[
                        RoundIconButton(
                            icon: Icons.edit_outlined,
                            tooltip: 'Editar grupo',
                            onPressed: () => _edit(context)),
                        const SizedBox(width: 8),
                        RoundIconButton(
                          icon: Icons.delete_outline_rounded,
                          tooltip: 'Apagar grupo',
                          onPressed: () => _delete(context),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 20),
                  _GroupHeader(group: group),
                  const SizedBox(height: 16),
                  AppText(group.description,
                      style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 16),
                  _GroupStats(group: group),
                  const SizedBox(height: 18),
                  // Só os membros veem e escrevem na conversa do grupo.
                  if (isMember) ...[
                    GradientButton(
                      label: unread == 0
                          ? 'Conversa do grupo'
                          : 'Conversa do grupo · $unread novas',
                      icon: Icons.forum_rounded,
                      onPressed: () => Navigator.pushNamed(
                          context, AppRoutes.groupChat,
                          arguments: group),
                    ),
                    const SizedBox(height: 12),
                  ],
                  // Só o dono junta outras pessoas ao grupo.
                  if (isOwner) ...[
                    OutlinedButton.icon(
                      onPressed: () => _addMember(context),
                      icon:
                          const Icon(Icons.person_add_alt_1_rounded, size: 18),
                      label: const AppText('Adicionar membros'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.link,
                        side: const BorderSide(color: AppColors.surfaceBorder),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (!isMember)
                    GradientButton(
                      label: 'Entrar no grupo',
                      icon: Icons.group_add_rounded,
                      onPressed: () => _join(context),
                    )
                  else if (!isOwner)
                    OutlinedButton.icon(
                      onPressed: () => _leave(context),
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: const AppText('Sair do grupo'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.errorBorder),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  if (group.reminder != null) ...[
                    const SizedBox(height: 22),
                    const SectionHeader(title: 'Lembrete do grupo'),
                    const SizedBox(height: 12),
                    _ReminderCard(
                      reminder: group.reminder!,
                      canEdit: isOwner,
                      onToggle: () => _toggleReminder(context),
                    ),
                    if (isMember && !isOwner) ...[
                      const SizedBox(height: 8),
                      const AppText(
                        'Só o dono liga e desliga o lembrete. Para deixares de o ver, desliga os Lembretes no Perfil.',
                        style:
                            TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                    ],
                  ],
                  const SizedBox(height: 22),
                  SectionHeader(
                    title: 'Membros',
                    counter: group.membersCount == 1
                        ? '1 membro'
                        : '${group.membersCount} membros',
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: AppTheme.card(),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (final member in group.members)
                          _MemberTile(
                            member: member,
                            isMe: me != null && member.user.isSamePerson(me),
                            onMessage: () => _openChat(context, member.user),
                            // O dono pode tirar os outros membros (mas não a si próprio).
                            onRemove: isOwner && member.role == GroupRole.member
                                ? () => _removeMember(context, member.user)
                                : null,
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.group});

  final StudyGroup group;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppColors.primaryGlow,
          ),
          child:
              const Icon(Icons.groups_rounded, color: Colors.white, size: 34),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(group.name,
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 2),
              AppText(tr('Criado por {}', [group.owner.name]),
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _GroupStats extends StatelessWidget {
  const _GroupStats({required this.group});

  final StudyGroup group;

  @override
  Widget build(BuildContext context) {
    final stats = [
      ('${group.membersCount}', 'Membros'),
      ('${group.sharedProjects}', 'Projetos'),
      (DateFormatter.shortDate(group.createdAt), 'Criado em'),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: AppTheme.card(),
      child: Row(
        children: [
          for (final (value, label) in stats)
            Expanded(
              child: Column(
                children: [
                  AppText(value,
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white)),
                  const SizedBox(height: 2),
                  AppText(label, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard(
      {required this.reminder, required this.canEdit, required this.onToggle});

  final GroupReminder reminder;

  /// Só o dono do grupo liga e desliga o lembrete.
  final bool canEdit;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: AppTheme.card(),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: const Color(0x33F2B33D),
            child: Icon(
              reminder.isActive
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_off_outlined,
              color: AppColors.gold,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  reminder.title,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white),
                ),
                AppText(reminder.schedule,
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          Switch(
            value: reminder.isActive,
            activeTrackColor: AppColors.primary,
            onChanged: canEdit ? (_) => onToggle() : null,
          ),
        ],
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile(
      {required this.member,
      required this.isMe,
      required this.onMessage,
      this.onRemove});

  final GroupMember member;
  final bool isMe;
  final VoidCallback onMessage;

  /// Só aparece para o dono do grupo.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final isOwner = member.role == GroupRole.owner;

    return ListTile(
      leading: PersonAvatar.user(member.user),
      title: AppText(
        isMe ? tr('{} (tu)', [member.user.name]) : member.user.name,
        style: const TextStyle(
            fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
      ),
      subtitle: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: isOwner ? AppColors.gold : AppColors.glass,
              borderRadius: BorderRadius.circular(999),
            ),
            child: AppText(
              member.role.label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color:
                    isOwner ? const Color(0xFF3D2800) : AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          AppText(tr('desde {}', [DateFormatter.shortDate(member.joinedAt)]),
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
      trailing: isMe
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: tr('Enviar mensagem'),
                  icon: const Icon(Icons.chat_bubble_outline_rounded,
                      color: AppColors.link),
                  onPressed: onMessage,
                ),
                if (onRemove != null)
                  IconButton(
                    tooltip: tr('Remover do grupo'),
                    icon: const Icon(Icons.person_remove_alt_1_outlined,
                        color: AppColors.error),
                    onPressed: onRemove,
                  ),
              ],
            ),
    );
  }
}
