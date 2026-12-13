import 'package:flutter/material.dart';

import '../controllers/message_controller.dart';
import '../models/user.dart';
import '../utils/app_colors.dart';
import '../utils/date_formatter.dart';
import '../utils/translations.dart';
import 'app_text.dart';
import 'person_avatar.dart';

/// Partes dos ecrãs de conversa (privada e do grupo).
/// Separador com o dia das mensagens (Hoje, Ontem ou a data).
class DayDivider extends StatelessWidget {
  const DayDivider({super.key, required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    var label = DateFormatter.longDate(date);
    if (DateFormatter.isToday(date)) label = 'Hoje';
    if (DateFormatter.isYesterday(date)) label = 'Ontem';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
            color: AppColors.glass, borderRadius: BorderRadius.circular(999)),
        child: AppText(label,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted)),
      ),
    );
  }
}

/// Balão de uma mensagem: à direita as minhas, à esquerda as dos outros.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.text,
    required this.sentAt,
    required this.isMine,
    this.sender,
    this.showSender = false,
    this.status,
  });

  final String text;
  final DateTime sentAt;
  final bool isMine;

  /// Quem escreveu, nas conversas de grupo (null nas minhas mensagens e nas
  /// conversas privadas).
  final User? sender;

  /// Primeira mensagem seguida desta pessoa: mostra a foto e o nome, como no
  /// WhatsApp. Nas seguintes fica só o balão.
  final bool showSender;

  /// "Lida" ou "Enviada", ao lado da hora.
  final String? status;

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(18);

    final person = sender;
    final bubble = ConstrainedBox(
      constraints:
          BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.72),
      child: Column(
        crossAxisAlignment:
            isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            margin: EdgeInsets.only(top: showSender ? 10 : 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: isMine ? AppColors.primaryGradient : null,
              color: isMine ? null : AppColors.surface,
              border:
                  isMine ? null : Border.all(color: AppColors.surfaceBorder),
              borderRadius: BorderRadius.only(
                topLeft: radius,
                topRight: radius,
                bottomLeft: isMine ? radius : const Radius.circular(4),
                bottomRight: isMine ? const Radius.circular(4) : radius,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Nome de quem escreveu, dentro do balão e com a cor da pessoa.
                if (person != null && showSender) ...[
                  AppText(
                    person.name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: PersonAvatar.colorFor(person.name),
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                AppText(text,
                    style: const TextStyle(
                        fontSize: 15, height: 1.35, color: Colors.white)),
              ],
            ),
          ),
          const SizedBox(height: 3),
          AppText(
            status == null
                ? DateFormatter.time(sentAt)
                : '${DateFormatter.time(sentAt)} · ${tr(status!)}',
            style: const TextStyle(fontSize: 11, color: AppColors.textSubtle),
          ),
        ],
      ),
    );

    // Conversa de grupo: a foto de quem escreveu fica à esquerda do balão.
    if (person != null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(top: showSender ? 10 : 0),
              child: showSender
                  ? PersonAvatar.user(person, radius: 16)
                  : const SizedBox(width: 32),
            ),
            const SizedBox(width: 8),
            bubble,
          ],
        ),
      );
    }

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: bubble,
    );
  }
}

/// Caixa de texto e botão para enviar uma mensagem.
class MessageInput extends StatelessWidget {
  const MessageInput(
      {super.key, required this.controller, required this.onSend});

  final TextEditingController controller;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.navBar,
        border: Border(top: BorderSide(color: AppColors.surfaceBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              onSubmitted: (_) => onSend(),
              textInputAction: TextInputAction.send,
              minLines: 1,
              maxLines: 4,
              maxLength: MessageController.maxLength,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: tr('Escreve uma mensagem…'),
                hintStyle: const TextStyle(color: AppColors.textSubtle),
                counterText: '',
                filled: true,
                fillColor: AppColors.glass,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(23),
              boxShadow: AppColors.primaryGlow,
            ),
            child: IconButton(
              tooltip: tr('Enviar mensagem'),
              icon:
                  const Icon(Icons.send_rounded, color: Colors.white, size: 20),
              onPressed: onSend,
            ),
          ),
        ],
      ),
    );
  }
}
