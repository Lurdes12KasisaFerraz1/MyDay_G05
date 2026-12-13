import '../utils/translations.dart';
import 'user.dart';

/// Membro de um grupo (tabela utilizador_grupo).
class GroupMember {
  const GroupMember(
      {required this.user, required this.role, required this.joinedAt});

  factory GroupMember.fromJson(Map<String, dynamic> json) {
    return GroupMember(
      user: User.fromJson(json),
      role: json['papel'] == 'dono' ? GroupRole.owner : GroupRole.member,
      joinedAt: DateTime.parse(json['dataEntrada'] as String),
    );
  }

  final User user;
  final GroupRole role;
  final DateTime joinedAt;
}

/// Lembrete partilhado pelo grupo (tabela lembrete com lem_gru_id).
class GroupReminder {
  GroupReminder(
      {required this.title, required this.schedule, this.isActive = true});

  factory GroupReminder.fromJson(Map<String, dynamic> json) {
    return GroupReminder(
      title: json['titulo'] as String,
      schedule: json['horario'] as String? ?? '',
      isActive: json['ativo'] == true,
    );
  }

  final String title;

  /// Dias e hora, por exemplo "Dias úteis · 18:30".
  final String schedule;
  bool isActive;
}

/// Grupo de estudo (tabela grupo).
class StudyGroup {
  StudyGroup({
    required this.id,
    required this.name,
    required this.description,
    required this.createdAt,
    required this.members,
    required this.sharedProjects,
    this.reminder,
  });

  factory StudyGroup.fromJson(Map<String, dynamic> json) {
    final reminder = json['lembrete'] as Map<String, dynamic>?;
    return StudyGroup(
      id: json['id'] as int,
      name: json['nome'] as String,
      description: json['descricao'] as String? ?? '',
      createdAt: DateTime.parse(json['dataCriacao'] as String),
      sharedProjects: json['projetosPartilhados'] as int? ?? 0,
      members: [
        for (final member in json['membros'] as List<dynamic>? ?? const [])
          GroupMember.fromJson(member as Map<String, dynamic>),
      ],
      reminder: reminder == null ? null : GroupReminder.fromJson(reminder),
    );
  }

  /// gru_id na base de dados.
  final int id;
  final String name;
  final String description;
  final DateTime createdAt;
  final List<GroupMember> members;

  /// Projetos de um membro partilhados com outro membro do grupo.
  final int sharedProjects;
  final GroupReminder? reminder;

  int get membersCount => members.length;

  User get owner {
    for (final member in members) {
      if (member.role == GroupRole.owner) return member.user;
    }
    return members.first.user;
  }

  /// Pessoas mostradas no cartão do grupo (no máximo três).
  List<User> get previewMembers =>
      [for (final member in members.take(3)) member.user];

  bool hasMember(User user) =>
      members.any((member) => member.user.isSamePerson(user));
}

enum GroupRole {
  owner('Dono'),
  member('Membro');

  const GroupRole(this.portugueseLabel);

  /// Nome em português; [label] devolve-o na língua da app.
  final String portugueseLabel;

  String get label => tr(portugueseLabel);
}
