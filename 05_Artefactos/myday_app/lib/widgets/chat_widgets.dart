import 'package:flutter/material.dart';

import '../controllers/message_controller.dart';
import '../utils/app_colors.dart';
import '../utils/date_formatter.dart';
import '../utils/translations.dart';
import 'app_text.dart';

/// Partes dos ecrãs de conversa (privada e do grupo).
/// Separador com o dia das mensagens (Hoje, Ontem ou a data).
class DayDivider extends StatelessWidget {
  const DayDivider({super.key, required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final label = DateFormatter.isSameDay(date, now)
        ? 'Hoje'
        : DateFormatter.isSameDay(date, DateTime(now.year, now.month, now.day - 1))
            ? 'Ontem'
            : DateFormatter.longDate(date);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(color: AppColors.glass, borderRadius: BorderRadius.circular(999)),
        child: AppText(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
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
    this.author,
    this.status,
  });

  final String text;
  final DateTime sentAt;
  final bool isMine;

  /// Nome de quem escreveu (na conversa do grupo).
  final String? author;

  /// "Lida" ou "Enviada", ao lado da hora.
  final String? status;

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(18);

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.75),
        child: Column(
          crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (author != null)
              Padding(
                padding: const EdgeInsets.only(top: 8, left: 4),
                child: AppText(
                  author!,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.link),
                ),
              ),
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: isMine ? AppColors.primaryGradient : null,
                color: isMine ? null : AppColors.surface,
                border: isMine ? null : Border.all(color: AppColors.surfaceBorder),
                borderRadius: BorderRadius.only(
                  topLeft: radius,
                  topRight: radius,
                  bottomLeft: isMine ? radius : const Radius.circular(4),
                  bottomRight: isMine ? const Radius.circular(4) : radius,
                ),
              ),
              child: AppText(text, style: const TextStyle(fontSize: 15, height: 1.35, color: Colors.white)),
            ),
            const SizedBox(height: 3),
            AppText(
              status == null ? DateFormatter.time(sentAt) : '${DateFormatter.time(sentAt)} · ${tr(status!)}',
              style: const TextStyle(fontSize: 11, color: AppColors.textSubtle),
            ),
          ],
        ),
      ),
    );
  }
}

/// Caixa de texto e botão para enviar uma mensagem.
class MessageInput extends StatelessWidget {
  const MessageInput({super.key, required this.controller, required this.onSend});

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
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
              icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
              onPressed: onSend,
            ),
          ),
        ],
      ),
    );
  }
}
