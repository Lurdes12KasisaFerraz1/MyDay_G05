import 'comment.dart';
import 'enums.dart';
import 'user.dart';

class Entry {
  Entry({
    required this.id,
    required this.title,
    required this.text,
    required this.subject,
    required this.project,
    required this.createdAt,
    this.projectId,
    this.visibility = EntryVisibility.private,
    this.location,
    this.latitude,
    this.longitude,
    this.imagePath,
    this.mediaType,
    this.mediaLabel,
    this.tags = const [],
    this.isFavorite = false,
    this.favoritesCount = 0,
    this.commentsCount = 0,
    this.author,
    List<Comment>? comments,
  }) : comments = comments ?? [];

  final String id;
  final String title;
  final String text;
  final Subject subject;
  final String project;

  /// nta_prj_id na base de dados.
  final int? projectId;
  final DateTime createdAt;
  final EntryVisibility visibility;
  final String? location;
  final double? latitude;
  final double? longitude;
  final String? imagePath;
  final AttachmentType? mediaType;
  final String? mediaLabel;
  final List<String> tags;
  final List<Comment> comments;
  bool isFavorite;
  int favoritesCount;
  int commentsCount;

  /// Dono do projeto (quem escreveu o registo).
  final User? author;

  bool get hasCoordinates => latitude != null && longitude != null;

  /// Cópia com os dados que só existem na app (foto escolhida, anexo,
  /// favorito e comentários já carregados), para não se perderem quando a
  /// nota volta da API depois de editada.
  Entry withLocalDataFrom(Entry previous) {
    return Entry(
      id: id,
      title: title,
      text: text,
      subject: subject,
      project: project,
      projectId: projectId,
      createdAt: createdAt,
      visibility: visibility,
      location: location,
      latitude: latitude,
      longitude: longitude,
      imagePath: previous.imagePath ?? imagePath,
      mediaType: previous.mediaType,
      mediaLabel: previous.mediaLabel,
      tags: tags,
      isFavorite: isFavorite,
      favoritesCount: favoritesCount,
      commentsCount: commentsCount,
      author: author ?? previous.author,
      comments: comments.isNotEmpty ? comments : previous.comments,
    );
  }
}
