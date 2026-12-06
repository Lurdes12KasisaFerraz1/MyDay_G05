import 'enums.dart';
import 'user.dart';

/// Membro de um grupo (tabela utilizador_grupo).
class GroupMember {
  const GroupMember({required this.user, required this.role, required this.joinedAt});

  final User user;
  final GroupRole role;
  final DateTime joinedAt;
}

/// Lembrete partilhado pelo grupo (tabela lembrete com lem_gru_id).
class GroupReminder {
  GroupReminder({required this.title, required this.schedule, this.isActive = true});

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
  List<User> get previewMembers => [for (final member in members.take(3)) member.user];

  bool hasMember(User user) => members.any((member) => member.user.isSamePerson(user));
}
