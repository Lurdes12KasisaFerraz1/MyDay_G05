import '../utils/translations.dart';
import 'entry.dart';
import 'entry_visibility.dart';
import 'subject.dart';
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
    this.photos = const [],
    this.isFavorite = false,
  });

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      id: json['id'] as int,
      author: User.fromJson(json['autor'] as Map<String, dynamic>),
      project: json['projeto'] as String? ?? '',
      subject: Subject.fromDiscipline(json['disciplina'] as String?),
      createdAt: DateTime.parse(json['data'] as String),
      title: json['titulo'] as String,
      text: json['texto'] as String? ?? '',
      visibility: EntryVisibility.fromApi(json['visibilidade'] as String?),
      commentsCount: json['numComentarios'] as int? ?? 0,
      favoritesCount: json['favoritos'] as int? ?? 0,
      photos: [
        for (final photo in json['fotos'] as List<dynamic>? ?? const [])
          EntryPhoto.fromJson(photo as Map<String, dynamic>),
      ],
      isFavorite: json['favorito'] == true,
    );
  }

  /// A publicação vista como registo, para abrir no Detalhe do registo
  /// (onde aparecem os comentários).
  Entry toEntry() {
    return Entry(
      id: '$id',
      title: title,
      text: text,
      subject: subject,
      project: project,
      createdAt: createdAt,
      visibility: visibility,
      imagePath: imagePath,
      photos: photos,
      author: author,
      isFavorite: isFavorite,
      favoritesCount: favoritesCount,
      commentsCount: commentsCount,
    );
  }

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

  /// Fotografias do registo (pode não ter nenhuma).
  final List<EntryPhoto> photos;

  /// A primeira fotografia, ou null se o registo não tiver fotos.
  String? get imagePath => photos.isEmpty ? null : photos.first.path;
  int favoritesCount;
  bool isFavorite;
}

enum CommunityFeed {
  following('A seguir'),
  discover('Descobrir'),
  groups('Grupos');

  const CommunityFeed(this.portugueseLabel);

  /// Nome em português; [label] devolve-o na língua da app.
  final String portugueseLabel;

  String get label => tr(portugueseLabel);
}
