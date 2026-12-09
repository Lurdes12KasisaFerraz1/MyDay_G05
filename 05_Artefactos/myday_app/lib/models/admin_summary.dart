/// Totais da base de dados para o ecrã de administração.
class AdminSummary {
  const AdminSummary({
    required this.users,
    required this.projects,
    required this.entries,
    this.blocked = 0,
    this.activeChallenges = 0,
  });

  factory AdminSummary.fromJson(Map<String, dynamic> json) {
    return AdminSummary(
      users: json['utilizadores'] as int,
      projects: json['projetos'] as int,
      entries: json['notas'] as int,
      blocked: json['bloqueadas'] as int? ?? 0,
      activeChallenges: json['desafiosAtivos'] as int? ?? 0,
    );
  }

  final int users;
  final int projects;
  final int entries;
  final int blocked;
  final int activeChallenges;
}
