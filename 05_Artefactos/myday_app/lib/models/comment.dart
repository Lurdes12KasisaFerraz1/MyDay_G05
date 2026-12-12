class Comment {
  const Comment({
    this.id,
    this.authorId,
    required this.authorName,
    required this.text,
    required this.createdAt,
    this.authorPhotoUrl,
    this.authorAvatar,
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    final author = json['autor'] as Map<String, dynamic>? ?? const {};
    return Comment(
      id: json['id'] as int?,
      authorId: author['id'] as int?,
      authorName: author['nome'] as String? ?? 'Utilizador',
      authorPhotoUrl: author['foto'] as String?,
      text: json['texto'] as String,
      createdAt: DateTime.parse(json['data'] as String),
    );
  }

  /// com_id na base de dados (para o apagar).
  final int? id;

  /// Quem escreveu o comentário (uti_id).
  final int? authorId;
  final String authorName;

  /// Foto do autor vinda da API (pode não existir: mostram-se as iniciais).
  final String? authorPhotoUrl;

  /// Imagem da app, para comentários criados só na app.
  final String? authorAvatar;
  final String text;
  final DateTime createdAt;
}
