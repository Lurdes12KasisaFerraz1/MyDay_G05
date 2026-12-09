import '../utils/app_images.dart';
import 'comment.dart';
import 'entry_visibility.dart';
import 'subject.dart';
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
    this.mediaPath,
    this.tags = const [],
    this.isFavorite = false,
    this.favoritesCount = 0,
    this.commentsCount = 0,
    this.author,
    List<Comment>? comments,
  }) : comments = comments ?? [];

  factory Entry.fromJson(Map<String, dynamic> json) {
    final subject = Subject.fromDiscipline(json['disciplina'] as String?);
    // Um registo pode ter um vídeo ou um áudio guardado na API.
    final video = json['video'] as String?;
    final audio = json['audio'] as String?;
    final mediaType = video != null
        ? AttachmentType.video
        : audio != null
            ? AttachmentType.audio
            : null;
    final comments = [
      for (final comment in json['comentarios'] as List<dynamic>? ?? const [])
        Comment.fromJson(comment as Map<String, dynamic>),
    ];
    return Entry(
      id: json['id'].toString(),
      projectId: json['projetoId'] as int?,
      title: json['titulo'] as String,
      text: json['texto'] as String? ?? '',
      subject: subject,
      project: json['projeto'] as String? ?? '',
      createdAt: DateTime.parse(json['data'] as String),
      visibility: EntryVisibility.fromApi(json['visibilidade'] as String?),
      location: json['local'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      // A foto guardada na API; sem foto, a imagem da disciplina.
      imagePath: json['foto'] as String? ?? AppImages.forSubject(subject),
      mediaType: mediaType,
      mediaLabel: mediaType?.label,
      mediaPath: video ?? audio,
      tags: [for (final tag in json['tags'] as List<dynamic>? ?? const []) tag as String],
      comments: comments,
      author: json['autor'] == null ? null : User.fromJson(json['autor'] as Map<String, dynamic>),
      isFavorite: json['favorito'] == true,
      favoritesCount: json['favoritos'] as int? ?? 0,
      commentsCount: json['numComentarios'] as int? ?? comments.length,
    );
  }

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

  /// Endereço do vídeo ou do áudio na API (/uploads/notas/...).
  final String? mediaPath;
  final List<String> tags;
  final List<Comment> comments;
  bool isFavorite;
  int favoritesCount;
  int commentsCount;

  /// Dono do projeto (quem escreveu o registo).
  final User? author;

  bool get hasCoordinates => latitude != null && longitude != null;

  /// Cópia com os dados que só existem na app (autor e comentários já
  /// carregados), para não se perderem quando a nota volta da API depois de editada.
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
      imagePath: imagePath,
      mediaType: mediaType,
      mediaLabel: mediaLabel,
      mediaPath: mediaPath,
      tags: tags,
      isFavorite: isFavorite,
      favoritesCount: favoritesCount,
      commentsCount: commentsCount,
      author: author ?? previous.author,
      comments: comments.isNotEmpty ? comments : previous.comments,
    );
  }
}

enum AttachmentType {
  photo('Foto'),
  video('Vídeo'),
  audio('Áudio'),
  location('Local');

  const AttachmentType(this.label);

  final String label;
}
