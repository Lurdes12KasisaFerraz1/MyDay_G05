import '../utils/translations.dart';

/// Desafio criado por um administrador (tabela desafio).
class Challenge {
  Challenge({
    required this.id,
    required this.title,
    required this.description,
    required this.start,
    required this.end,
    required this.creator,
    required this.status,
    this.participants = 0,
    this.isParticipating = false,
  });

  factory Challenge.fromJson(Map<String, dynamic> json) {
    return Challenge(
      id: json['id'] as int,
      title: json['titulo'] as String,
      description: json['descricao'] as String? ?? '',
      start: DateTime.parse(json['inicio'] as String),
      end: DateTime.parse(json['fim'] as String),
      creator: json['criador'] as String? ?? 'Administrador',
      status: ChallengeStatus.fromApi(json['estado'] as String?),
      participants: json['participantes'] as int? ?? 0,
      isParticipating: json['participo'] == true,
    );
  }

  final int id;
  final String title;
  final String description;
  final DateTime start;
  final DateTime end;

  /// Nome do administrador que o criou.
  final String creator;
  final ChallengeStatus status;

  /// Quantas pessoas se inscreveram (tabela utilizador_desafio).
  final int participants;

  /// Se o utilizador com sessão já está inscrito (participo, na API).
  /// No mockup o botão passa de "Participar" a "A participar".
  bool isParticipating;

  /// Um desafio com quatro semanas ou mais é o "Desafio do mês".
  bool get isMonthly => end.difference(start).inDays >= 27;
}

enum ChallengeStatus {
  scheduled('Agendado'),
  active('Ativo'),
  finished('Terminado');

  const ChallengeStatus(this.portugueseLabel);

  /// Nome em português; [label] devolve-o na língua da app.
  final String portugueseLabel;

  String get label => tr(portugueseLabel);

  static ChallengeStatus fromApi(String? value) {
    return switch (value) {
      'agendado' => ChallengeStatus.scheduled,
      'terminado' => ChallengeStatus.finished,
      _ => ChallengeStatus.active,
    };
  }
}
