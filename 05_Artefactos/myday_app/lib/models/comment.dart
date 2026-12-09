class Comment {
  const Comment({
    required this.authorName,
    required this.text,
    required this.createdAt,
    this.authorPhotoUrl,
    this.authorAvatar,
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    final author = json['autor'] as Map<String, dynamic>? ?? const {};
    return Comment(
      authorName: author['nome'] as String? ?? 'Utilizador',
      authorPhotoUrl: author['foto'] as String?,
      text: json['texto'] as String,
      createdAt: DateTime.parse(json['data'] as String),
    );
  }

  final String authorName;

  /// Foto do autor vinda da API (pode não existir: mostram-se as iniciais).
  final String? authorPhotoUrl;

  /// Imagem da app, para comentários criados só na app.
  final String? authorAvatar;
  final String text;
  final DateTime createdAt;
}
