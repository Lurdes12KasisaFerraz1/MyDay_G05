import '../utils/translations.dart';
import 'comment.dart';
import 'entry_visibility.dart';
import 'subject.dart';
import 'user.dart';

/// Uma fotografia do registo guardada na API (tabela ficheiro).
class EntryPhoto {
  const EntryPhoto({required this.id, required this.path});

  factory EntryPhoto.fromJson(Map<String, dynamic> json) {
    return EntryPhoto(id: json['id'] as int, path: json['caminho'] as String);
  }

  final int id;
  final String path;
}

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
    this.photos = const [],
    this.videoPath,
    this.audioPath,
    this.tags = const [],
    this.isFavorite = false,
    this.favoritesCount = 0,
    this.commentsCount = 0,
    this.author,
    List<Comment>? comments,
  }) : comments = comments ?? [];

  factory Entry.fromJson(Map<String, dynamic> json) {
    final subject = Subject.fromDiscipline(json['disciplina'] as String?);

    final photos = [
      for (final photo in json['fotos'] as List<dynamic>? ?? const [])
        EntryPhoto.fromJson(photo as Map<String, dynamic>),
    ];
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
      // A primeira foto guardada na API; sem fotos, o registo não tem imagem
      // (assim os registos da mesma disciplina não ficam todos iguais).
      imagePath: photos.isEmpty ? null : photos.first.path,
      photos: photos,
      videoPath: json['video'] as String?,
      audioPath: json['audio'] as String?,
      tags: [
        for (final tag in json['tags'] as List<dynamic>? ?? const [])
          tag as String
      ],
      comments: comments,
      author: json['autor'] == null
          ? null
          : User.fromJson(json['autor'] as Map<String, dynamic>),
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

  /// Fotografias guardadas na API (até 5).
  final List<EntryPhoto> photos;

  /// Endereços do vídeo e do áudio na API (/uploads/notas/...), se existirem.
  final String? videoPath;
  final String? audioPath;

  /// Texto curto com os anexos, por exemplo "Vídeo e áudio" (ou null).
  String? get mediaLabel {
    if (videoPath != null && audioPath != null) return 'Vídeo e áudio';
    if (videoPath != null) return AttachmentType.video.label;
    if (audioPath != null) return AttachmentType.audio.label;
    return null;
  }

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
      photos: photos,
      videoPath: videoPath,
      audioPath: audioPath,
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

  const AttachmentType(this.portugueseLabel);

  /// Nome em português; [label] devolve-o na língua da app.
  final String portugueseLabel;

  String get label => tr(portugueseLabel);
}
