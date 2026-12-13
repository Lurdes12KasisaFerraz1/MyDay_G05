import 'dart:async';

import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/message_controller.dart';
import '../models/group_message.dart';
import '../models/study_group.dart';
import '../utils/app_colors.dart';
import '../utils/app_exception.dart';
import '../utils/date_formatter.dart';
import '../utils/messages.dart';
import '../widgets/app_text.dart';
import '../widgets/chat_widgets.dart';
import '../widgets/round_icon_button.dart';

/// Conversa de um grupo de estudo: todos os membros leem e escrevem.
class GroupChatScreen extends StatefulWidget {
  const GroupChatScreen({
    super.key,
    required this.group,
    required this.messageController,
    required this.authController,
  });

  final StudyGroup group;
  final MessageController messageController;
  final AuthController authController;

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final _textController = TextEditingController();

  /// Com a conversa aberta, procura mensagens novas de 5 em 5 segundos.
  Timer? _timer;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await widget.messageController.loadGroupMessages(widget.group.id);
      // Com a conversa aberta, as mensagens ficam vistas.
      await widget.messageController.markGroupAsRead(widget.group.id);
      if (mounted && _error != null) setState(() => _error = null);
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _send() async {
    final text = _textController.text;
    if (text.trim().isEmpty) return;
    _textController.clear();
    try {
      await widget.messageController.sendToGroup(widget.group.id, text);
      await widget.messageController.markGroupAsRead(widget.group.id);
    } on AppException catch (error) {
      // Devolve o texto para não se perder.
      _textController.text = text;
      if (mounted) await showErrorAlert(context, error);
    }
  }

  /// Toque longo numa mensagem: quem a escreveu (ou o dono do grupo) apaga-a.
  Future<void> _deleteMessage(GroupMessage message) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Apagar mensagem?',
      message: 'A mensagem deixa de aparecer para todos os membros do grupo.',
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.messageController
          .deleteGroupMessage(widget.group.id, message);
      if (mounted) showMessage(context, 'Mensagem apagada.');
    } on AppException catch (error) {
      if (mounted) await showErrorAlert(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    final me = widget.authController.currentUser;
    final isOwner = me != null && group.owner.isSamePerson(me);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              decoration: const BoxDecoration(
                border:
                    Border(bottom: BorderSide(color: AppColors.surfaceBorder)),
              ),
              child: Row(
                children: [
                  RoundIconButton(
                    icon: Icons.chevron_left_rounded,
                    tooltip: 'Voltar',
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          group.name,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white),
                        ),
                        AppText('${group.membersCount} membros',
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: widget.messageController,
                builder: (context, _) {
                  final messages =
                      widget.messageController.groupMessages(group.id);
                  if (messages.isEmpty) {
                    return Center(
                      child: AppText(
                        _error ?? 'Ainda não há mensagens. Escreve a primeira!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 15,
                            color: _error != null
                                ? AppColors.error
                                : AppColors.textMuted),
                      ),
                    );
                  }

                  // Lista invertida: a mensagem mais recente fica sempre visível em baixo.
                  final reversed = messages.reversed.toList();
                  return ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    itemCount: reversed.length,
                    itemBuilder: (context, index) {
                      final message = reversed[index];
                      final older = index + 1 < reversed.length
                          ? reversed[index + 1]
                          : null;
                      final startsNewDay = older == null ||
                          !DateFormatter.isSameDay(
                              older.sentAt, message.sentAt);
                      final isMine =
                          me != null && message.author.isSamePerson(me);
                      // Como no WhatsApp: a foto e o nome só aparecem na primeira
                      // de várias mensagens seguidas da mesma pessoa.
                      final startsRun = older == null ||
                          startsNewDay ||
                          !older.author.isSamePerson(message.author);

                      return Column(
                        children: [
                          if (startsNewDay) DayDivider(date: message.sentAt),
                          GestureDetector(
                            // As minhas mensagens (ou todas, se for o dono) apagam-se com um toque longo.
                            onLongPress: isMine || isOwner
                                ? () => _deleteMessage(message)
                                : null,
                            child: MessageBubble(
                              text: message.text,
                              sentAt: message.sentAt,
                              isMine: isMine,
                              sender: isMine ? null : message.author,
                              showSender: startsRun,
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
            MessageInput(controller: _textController, onSend: _send),
          ],
        ),
      ),
    );
  }
}
