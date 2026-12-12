import '../utils/app_images.dart';
import 'entry_visibility.dart';
import 'subject.dart';

/// Projeto do estudante (tabela projeto). O número de registos e a última
/// atividade são calculados a partir das notas, por isso não ficam aqui.
class Project {
  const Project({
    this.id,
    this.ownerId,
    this.disciplineId,
    this.disciplineName,
    required this.name,
    required this.coverImage,
    required this.visibility,
    required this.subject,
    required this.description,
  });

  factory Project.fromJson(Map<String, dynamic> json) {
    final disciplineName = json['disciplina'] as String?;
    final subject = Subject.fromDiscipline(disciplineName);
    // A capa é uma imagem da app (assets/...) ou uma foto enviada
    // (/uploads/capas/...). Sem capa, usa-se a imagem da disciplina.
    final cover = json['capa'] as String?;
    return Project(
      id: json['id'] as int,
      ownerId: json['donoId'] as int?,
      disciplineId: json['disciplinaId'] as int?,
      name: json['nome'] as String,
      description: json['descricao'] as String? ?? '',
      visibility: EntryVisibility.fromApi(json['visibilidade'] as String?),
      subject: subject,
      disciplineName: disciplineName,
      coverImage: cover ?? AppImages.forSubject(subject),
    );
  }

  /// prj_id na base de dados.
  final int? id;

  /// Dono do projeto (prj_uti_id). Só ele escreve registos neste projeto.
  final int? ownerId;
  final String name;

  /// Imagem da app ou endereço de uma foto na API; mostra-se com AppImages.provider.
  final String coverImage;
  final EntryVisibility visibility;

  /// Disciplina do projeto (prj_dis_id). Os registos do projeto herdam-na.
  final Subject subject;

  /// prj_dis_id, ou null se o projeto não tiver disciplina.
  final int? disciplineId;

  /// Nome da disciplina (dis_nome), ou null se o projeto não tiver disciplina.
  final String? disciplineName;
  final String description;

  /// Cópia do projeto com outra capa.
  Project withCover(String cover) {
    return Project(
      id: id,
      ownerId: ownerId,
      disciplineId: disciplineId,
      disciplineName: disciplineName,
      name: name,
      coverImage: cover,
      visibility: visibility,
      subject: subject,
      description: description,
    );
  }
}
