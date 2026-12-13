import 'dart:async';

import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/message_controller.dart';
import '../controllers/project_controller.dart';
import '../models/group_message.dart';
import '../models/study_group.dart';
import '../models/user.dart';
import '../utils/app_colors.dart';
import '../utils/app_routes.dart';
import '../utils/app_theme.dart';
import '../utils/date_formatter.dart';
import '../utils/translations.dart';
import '../widgets/app_background.dart';
import '../widgets/app_text.dart';
import '../widgets/person_avatar.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/screen_title.dart';

/// Lista das conversas do utilizador: as privadas e as dos grupos de que é
/// membro, todas juntas e da mais recente para a mais antiga (como no WhatsApp).
/// Os grupos continuam também em Projetos, com os membros e os projetos partilhados.
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({
    super.key,
    required this.messageController,
    required this.projectController,
    required this.authController,
  });

  final MessageController messageController;
  final ProjectController projectController;
  final AuthController authController;

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  MessageController get messageController => widget.messageController;

  /// Com a lista aberta, procura mensagens novas de 10 em 10 segundos.
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _refresh());
  }

  /// Procura mensagens novas nas conversas privadas e nos grupos.
  Future<void> _refresh() async {
    final groupIds = [
      for (final group in widget.projectController.myGroups) group.id
    ];
    await Future.wait([
      messageController.refresh(),
      messageController.refreshGroups(groupIds),
    ]);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _openChat(BuildContext context, User contact) {
    Navigator.pushNamed(context, AppRoutes.chat, arguments: contact);
  }

  void _openGroupChat(BuildContext context, StudyGroup group) {
    Navigator.pushNamed(context, AppRoutes.groupChat, arguments: group);
  }

  /// Junta as conversas privadas e as dos grupos numa só lista, ordenada pela
  /// última mensagem. Um grupo ainda sem mensagens conta pela data de criação.
  List<({DateTime when, Widget tile})> _chatTiles(BuildContext context) {
    final tiles = <({DateTime when, Widget tile})>[];

    for (final conversation in messageController.conversations) {
      tiles.add((
        when: conversation.lastMessage.sentAt,
        tile: _ConversationTile(
          conversation: conversation,
          onTap: () => _openChat(context, conversation.contact),
        ),
      ));
    }

    for (final group in widget.projectController.myGroups) {
      final lastMessage = messageController.lastGroupMessage(group.id);
      tiles.add((
        when: lastMessage?.sentAt ?? group.createdAt,
        tile: _GroupConversationTile(
          group: group,
          lastMessage: lastMessage,
          unread: messageController.groupUnread(group.id),
          currentUser: widget.authController.currentUser,
          onTap: () => _openGroupChat(context, group),
        ),
      ));
    }

    tiles.sort((a, b) => b.when.compareTo(a.when));
    return tiles;
  }

  Future<void> _newMessage(BuildContext context) async {
    final contacts = messageController.contacts;
    final contact = await showModalBottomSheet<User>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: AppText('Nova mensagem',
                  style: Theme.of(sheetContext).textTheme.titleLarge),
            ),
            // Com muitas pessoas, a lista faz scroll dentro da folha.
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: contacts.length,
                itemBuilder: (context, index) {
                  final user = contacts[index];
                  return ListTile(
                    leading: PersonAvatar.user(user),
                    title: AppText(user.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, color: Colors.white)),
                    subtitle: AppText(user.course,
                        style: Theme.of(sheetContext).textTheme.bodySmall),
                    onTap: () => Navigator.pop(sheetContext, user),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (contact != null && context.mounted) _openChat(context, contact);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        tooltip: tr('Nova mensagem'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _newMessage(context),
        child: const Icon(Icons.edit_outlined),
      ),
      body: AppBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable:
                Listenable.merge([messageController, widget.projectController]),
            builder: (context, _) {
              final tiles = _chatTiles(context);

              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        RoundIconButton(
                          icon: Icons.chevron_left_rounded,
                          tooltip: 'Voltar',
                          onPressed: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(child: ScreenTitle('Mensagens')),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Expanded(
                      // Puxar para baixo procura mensagens novas.
                      child: RefreshIndicator(
                        onRefresh: _refresh,
                        child: tiles.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: const [_EmptyMessages()],
                              )
                            : ListView.builder(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.only(bottom: 96),
                                itemCount: tiles.length,
                                itemBuilder: (context, index) => Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: AppTheme.card(),
                                  clipBehavior: Clip.antiAlias,
                                  child: tiles[index].tile,
                                ),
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

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.conversation, required this.onTap});

  final Conversation conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (:contact, :lastMessage, :unread) = conversation;
    final isMine = lastMessage.senderId != contact.id;
    final hasUnread = unread > 0;

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: PersonAvatar.user(contact, radius: 24),
      title: AppText(
        contact.name,
        style: const TextStyle(
            fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
      ),
      subtitle: AppText(
        isMine ? tr('Tu: {}', [lastMessage.text]) : lastMessage.text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13,
          fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w500,
          color: hasUnread ? Colors.white : AppColors.textMuted,
        ),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          AppText(
            DateFormatter.when(lastMessage.sentAt),
            style: TextStyle(
                fontSize: 12,
                color: hasUnread ? AppColors.link : AppColors.textSubtle),
          ),
          const SizedBox(height: 6),
          if (hasUnread)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(999)),
              child: AppText(
                '$unread',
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

/// Conversa de um grupo na lista: o nome do grupo, quem escreveu por último
/// e o número de mensagens por ler.
class _GroupConversationTile extends StatelessWidget {
  const _GroupConversationTile({
    required this.group,
    required this.lastMessage,
    required this.unread,
    required this.currentUser,
    required this.onTap,
  });

  final StudyGroup group;
  final GroupMessage? lastMessage;
  final int unread;
  final User? currentUser;
  final VoidCallback onTap;

  String get _preview {
    final message = lastMessage;
    if (message == null) {
      return tr('Ainda não há mensagens. Escreve a primeira!');
    }
    final me = currentUser;
    if (me != null && message.author.isSamePerson(me)) {
      return tr('Tu: {}', [message.text]);
    }
    return '${message.author.firstName}: ${message.text}';
  }

  @override
  Widget build(BuildContext context) {
    final message = lastMessage;
    final hasUnread = unread > 0;

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: const CircleAvatar(
        radius: 24,
        backgroundColor: AppColors.primary,
        child: Icon(Icons.groups_rounded, color: Colors.white),
      ),
      title: AppText(
        group.name,
        style: const TextStyle(
            fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
      ),
      subtitle: AppText(
        _preview,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13,
          fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w500,
          color: hasUnread ? Colors.white : AppColors.textMuted,
        ),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (message != null)
            AppText(
              DateFormatter.when(message.sentAt),
              style: TextStyle(
                  fontSize: 12,
                  color: hasUnread ? AppColors.link : AppColors.textSubtle),
            ),
          const SizedBox(height: 6),
          if (hasUnread)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(999)),
              child: AppText(
                '$unread',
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

class _EmptyMessages extends StatelessWidget {
  const _EmptyMessages();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          Icon(Icons.chat_bubble_outline_rounded,
              size: 48, color: AppColors.textSubtle),
          SizedBox(height: 12),
          AppText(
            'Ainda não tens conversas.\nCarrega no lápis para escrever a alguém.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 15, height: 1.4, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
