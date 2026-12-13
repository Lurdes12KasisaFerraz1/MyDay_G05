import '../utils/translations.dart';

/// Área de uma disciplina. Define a cor e a imagem usadas na interface.
enum Subject {
  mathematics('Matemática'),
  databases('Bases de Dados'),
  mobile('Prog. Móvel'),
  chemistry('Química'),
  biology('Biologia'),
  design('Design'),

  /// Projeto ou registo sem disciplina (prj_dis_id nulo).
  none('Sem disciplina');

  const Subject(this.portugueseLabel);

  /// Nome em português; [label] devolve-o na língua da app.
  final String portugueseLabel;

  String get label => tr(portugueseLabel);

  /// Área a partir do nome da disciplina que vem da base de dados.
  static Subject fromDiscipline(String? name) {
    final value = (name ?? '').trim().toLowerCase();
    if (value.isEmpty) return Subject.none;
    if (value.contains('dados')) return Subject.databases;
    if (value.contains('móve') || value.contains('program')) {
      return Subject.mobile;
    }
    if (value.contains('biolog') || value.contains('bioq')) {
      return Subject.biology;
    }
    if (value.contains('quím')) return Subject.chemistry;
    if (value.contains('desenho') ||
        value.contains('design') ||
        value.contains('ilustra')) {
      return Subject.design;
    }
    return Subject.mathematics;
  }
}
