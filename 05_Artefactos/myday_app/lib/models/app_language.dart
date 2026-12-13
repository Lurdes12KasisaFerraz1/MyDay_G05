/// Línguas que aparecem no ecrã Língua. O francês ainda não está traduzido
/// ([isTranslated] é falso): aparece como "Em breve" e não se escolhe.
enum AppLanguage {
  pt('PT', 'Português', 'Português'),
  en('EN', 'English', 'Inglês'),
  fr('FR', 'Français', 'Francês', isTranslated: false);

  const AppLanguage(this.code, this.nativeName, this.portugueseName,
      {this.isTranslated = true});

  final String code;

  /// Nome da língua escrito nela própria (English, Français).
  final String nativeName;

  /// Nome da língua em português; mostra-se traduzido com tr().
  final String portugueseName;
  final bool isTranslated;
}
