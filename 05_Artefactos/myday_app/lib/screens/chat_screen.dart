import 'dart:async';

import 'package:flutter/material.dart';

import '../controllers/message_controller.dart';
import '../models/message.dart';
import '../models/user.dart';
import '../utils/app_colors.dart';
import '../utils/app_exception.dart';
import '../utils/date_formatter.dart';
import '../utils/messages.dart';
import '../utils/translations.dart';
import '../widgets/app_text.dart';
import '../widgets/chat_widgets.dart';
import '../widgets/person_avatar.dart';
import '../widgets/round_icon_button.dart';

/// Conversa privada com outro utilizador.
class ChatScreen extends StatefulWidget {
  const ChatScreen(
      {super.key, required this.contact, required this.messageController});

  final User contact;
  final MessageController messageController;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _textController = TextEditingController();

  /// Com a conversa aberta, procura mensagens novas de 5 em 5 segundos.
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Marcar como lidas notifica os ouvintes, por isso espera pelo fim do build.
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _refresh());
  }

  Future<void> _refresh() async {
    await widget.messageController.refresh();
    if (mounted) await widget.messageController.markAsRead(widget.contact);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _textController.text;
    if (text.trim().isEmpty) return;
    _textController.clear();
    try {
      await widget.messageController.send(widget.contact, text);
    } on AppException catch (error) {
      // Devolve o texto para não se perder.
      _textController.text = text;
      if (mounted) await showErrorAlert(context, error);
    }
  }

  /// Toque longo numa mensagem minha: apaga-a (sai para as duas pessoas).
  Future<void> _deleteMessage(Message message) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Apagar mensagem?',
      message: 'A mensagem deixa de aparecer para as duas pessoas.',
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.messageController.deleteMessage(message);
      if (mounted) showMessage(context, 'Mensagem apagada.');
    } on AppException catch (error) {
      if (mounted) await showErrorAlert(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final contact = widget.contact;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _ChatHeader(contact: contact),
            Expanded(
              child: ListenableBuilder(
                listenable: widget.messageController,
                builder: (context, _) {
                  final messages =
                      widget.messageController.messagesWith(contact);
                  if (messages.isEmpty) {
                    return Center(
                      child: AppText(
                        tr('Diz olá a {}!', [contact.firstName]),
                        style: const TextStyle(
                            fontSize: 15, color: AppColors.textMuted),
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
                      final isMine = message.senderId != contact.id;

                      return Column(
                        children: [
                          if (startsNewDay) DayDivider(date: message.sentAt),
                          GestureDetector(
                            // As minhas mensagens apagam-se com um toque longo.
                            onLongPress:
                                isMine ? () => _deleteMessage(message) : null,
                            child: MessageBubble(
                              text: message.text,
                              sentAt: message.sentAt,
                              isMine: isMine,
                              // Só a última mensagem enviada mostra se já foi lida.
                              status: isMine && index == 0
                                  ? (message.isRead ? 'Lida' : 'Enviada')
                                  : null,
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

class _ChatHeader extends StatelessWidget {
  const _ChatHeader({required this.contact});

  final User contact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.surfaceBorder)),
      ),
      child: Row(
        children: [
          RoundIconButton(
            icon: Icons.chevron_left_rounded,
            tooltip: 'Voltar',
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 12),
          PersonAvatar.user(contact),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  contact.name,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white),
                ),
                AppText(contact.course,
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
