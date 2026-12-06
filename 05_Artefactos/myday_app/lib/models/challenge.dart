/// Desafio criado por um administrador (tabela desafio).
class Challenge {
  const Challenge({
    required this.id,
    required this.title,
    required this.description,
    required this.start,
    required this.end,
    required this.creator,
    required this.status,
  });

  final int id;
  final String title;
  final String description;
  final DateTime start;
  final DateTime end;

  /// Nome do administrador que o criou.
  final String creator;
  final ChallengeStatus status;
}

enum ChallengeStatus {
  scheduled('Agendado'),
  active('Ativo'),
  finished('Terminado');

  const ChallengeStatus(this.label);

  final String label;

  static ChallengeStatus fromApi(String? value) {
    return switch (value) {
      'agendado' => ChallengeStatus.scheduled,
      'terminado' => ChallengeStatus.finished,
      _ => ChallengeStatus.active,
    };
  }
}

/// Totais da base de dados para o ecrã de administração.
class AdminSummary {
  const AdminSummary({required this.users, required this.projects, required this.entries});

  final int users;
  final int projects;
  final int entries;
}
