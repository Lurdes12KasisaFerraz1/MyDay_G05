/// Disciplina (tabela disciplina).
class Discipline {
  const Discipline({required this.id, required this.name, this.area});

  factory Discipline.fromJson(Map<String, dynamic> json) {
    return Discipline(id: json['id'] as int, name: json['nome'] as String, area: json['area'] as String?);
  }

  final int id;
  final String name;
  final String? area;
}
