import 'user.dart';

/// Mensagem privada entre dois utilizadores (tabela mensagem).
class Message {
  Message({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.contact,
    required this.text,
    required this.sentAt,
    this.readAt,
  });

  final int id;
  final int senderId;
  final int receiverId;

  /// A outra pessoa da conversa (vista por quem tem a sessão iniciada).
  final User contact;
  final String text;
  final DateTime sentAt;

  /// Fica null até o destinatário abrir a conversa.
  DateTime? readAt;

  bool get isRead => readAt != null;

  bool isFrom(User user) => senderId == user.id;
}
