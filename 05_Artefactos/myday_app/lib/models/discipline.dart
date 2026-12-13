/// Disciplina (tabela disciplina).
class Discipline {
  const Discipline(
      {required this.id,
      required this.name,
      this.area,
      this.projectsCount = 0});

  factory Discipline.fromJson(Map<String, dynamic> json) {
    return Discipline(
      id: json['id'] as int,
      name: json['nome'] as String,
      area: json['area'] as String?,
      projectsCount: json['projetos'] as int? ?? 0,
    );
  }

  final int id;
  final String name;
  final String? area;

  /// Quantos projetos usam esta disciplina (só se apaga se for 0).
  final int projectsCount;
}
