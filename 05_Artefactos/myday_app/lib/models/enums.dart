/// Área de uma disciplina. Define a cor e a imagem usadas na interface.
enum Subject {
  mathematics('Matemática'),
  databases('Bases de Dados'),
  mobile('Prog. Móvel'),
  chemistry('Química'),
  biology('Biologia'),
  design('Design');

  const Subject(this.label);

  final String label;

  /// Área a partir do nome da disciplina que vem da base de dados.
  static Subject fromDiscipline(String? name) {
    final value = (name ?? '').toLowerCase();
    if (value.contains('dados')) return Subject.databases;
    if (value.contains('móve') || value.contains('program')) return Subject.mobile;
    if (value.contains('biolog') || value.contains('bioq')) return Subject.biology;
    if (value.contains('quím')) return Subject.chemistry;
    if (value.contains('desenho') || value.contains('design') || value.contains('ilustra')) return Subject.design;
    return Subject.mathematics;
  }
}

enum EntryVisibility {
  private('Privado', 'privado'),
  friends('Só amigos', 'amigos'),
  public('Público', 'publico');

  const EntryVisibility(this.label, this.apiValue);

  final String label;

  /// Valor guardado em nta_visibilidade e prj_visibilidade.
  final String apiValue;

  static EntryVisibility fromApi(String? value) {
    return EntryVisibility.values.firstWhere(
      (visibility) => visibility.apiValue == value,
      orElse: () => EntryVisibility.private,
    );
  }
}

/// Estado de um ecrã que depende da API.
enum LoadStatus { idle, loading, success, error }

enum AttachmentType {
  photo('Foto'),
  video('Vídeo'),
  audio('Áudio'),
  location('Local');

  const AttachmentType(this.label);

  final String label;
}

enum CommunityFeed {
  following('A seguir'),
  discover('Descobrir'),
  groups('Grupos');

  const CommunityFeed(this.label);

  final String label;
}

enum UserRole {
  student('Estudante'),
  admin('Administrador'),
  guest('Convidado');

  const UserRole(this.label);

  final String label;
}

enum GroupRole {
  owner('Dono'),
  member('Membro');

  const GroupRole(this.label);

  final String label;
}

enum VerificationChannel {
  email('email'),
  sms('SMS');

  const VerificationChannel(this.label);

  final String label;
}

enum VerificationPurpose { signup, login, passwordReset }

enum ImageCategory {
  mathematics('Matemática'),
  databases('Bases de Dados'),
  programming('Programação'),
  chemistry('Química'),
  study('Estudo');

  const ImageCategory(this.label);

  final String label;
}
