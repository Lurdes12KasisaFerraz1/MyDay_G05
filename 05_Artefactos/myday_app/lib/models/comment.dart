class Comment {
  const Comment({
    required this.authorName,
    required this.text,
    required this.createdAt,
    this.authorPhotoUrl,
    this.authorAvatar,
  });

  final String authorName;

  /// Foto do autor vinda da API (pode não existir: mostram-se as iniciais).
  final String? authorPhotoUrl;

  /// Imagem da app, para comentários criados só na app.
  final String? authorAvatar;
  final String text;
  final DateTime createdAt;
}
