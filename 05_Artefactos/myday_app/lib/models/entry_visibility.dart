import '../utils/translations.dart';

enum EntryVisibility {
  private('Privado', 'privado'),
  friends('Só amigos', 'amigos'),
  public('Público', 'publico');

  const EntryVisibility(this.portugueseLabel, this.apiValue);

  /// Nome em português; [label] devolve-o na língua da app.
  final String portugueseLabel;

  String get label => tr(portugueseLabel);

  /// Valor guardado em nta_visibilidade e prj_visibilidade.
  final String apiValue;

  static EntryVisibility fromApi(String? value) {
    return EntryVisibility.values.firstWhere(
      (visibility) => visibility.apiValue == value,
      orElse: () => EntryVisibility.private,
    );
  }
}
