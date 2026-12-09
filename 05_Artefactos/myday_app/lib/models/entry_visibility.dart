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
