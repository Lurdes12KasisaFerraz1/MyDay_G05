import 'user.dart';

/// Mensagem da conversa de um grupo (tabela mensagem, com msg_gru_id).
class GroupMessage {
  GroupMessage(
      {required this.id,
      required this.author,
      required this.text,
      required this.sentAt});

  factory GroupMessage.fromJson(Map<String, dynamic> json) {
    return GroupMessage(
      id: json['id'] as int,
      author: User.fromJson(json['autor'] as Map<String, dynamic>),
      text: json['texto'] as String,
      sentAt: DateTime.parse(json['dataEnvio'] as String),
    );
  }

  final int id;
  final User author;
  final String text;
  final DateTime sentAt;
}
