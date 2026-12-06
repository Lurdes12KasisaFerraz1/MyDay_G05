import 'enums.dart';
import 'user.dart';

/// Publicação na Comunidade: um registo (nota) de outra pessoa que o
/// utilizador pode ver.
class Post {
  Post({
    required this.id,
    required this.author,
    required this.project,
    required this.subject,
    required this.createdAt,
    required this.title,
    required this.text,
    required this.visibility,
    required this.commentsCount,
    required this.favoritesCount,
    this.isFavorite = false,
  });

  /// nta_id na base de dados.
  final int id;
  final User author;
  final String project;
  final Subject subject;
  final DateTime createdAt;
  final String title;
  final String text;
  final EntryVisibility visibility;
  final int commentsCount;
  int favoritesCount;
  bool isFavorite;
}
