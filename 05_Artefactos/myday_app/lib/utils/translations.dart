import '../models/app_language.dart';
import 'english_texts.dart';

/// Língua em que a app está a ser mostrada. O SettingsController muda-a
/// quando o utilizador escolhe outra no ecrã Língua.
class AppStrings {
  AppStrings._();

  static AppLanguage language = AppLanguage.pt;

  static bool get isEnglish => language == AppLanguage.en;
}

/// Traduz um texto da app, escrito em português, para a língua escolhida.
///
/// Cada {} do texto é trocado, por ordem, por um dos [values] (um nome, um
/// título…). Exemplo: tr('Agora segues {}.', [person.firstName]).
///
/// Os números também são tratados: "3 registos" usa a tradução de
/// "# registos" e o 3 volta para o sítio do #.
String tr(String text, [List<Object> values = const []]) {
  var result = _translate(text);
  for (final value in values) {
    result = result.replaceFirst('{}', '$value');
  }
  return result;
}

String _translate(String text) {
  if (!AppStrings.isEnglish) return text;

  final exactText = englishTexts[text];
  if (exactText != null) return exactText;

  // Procura o texto com os números trocados por #.
  final numberPattern = RegExp(r'\d+([.,]\d+)?');
  final numbers = [
    for (final match in numberPattern.allMatches(text)) match.group(0)!
  ];
  if (numbers.isEmpty) return text;

  final textWithNumbers = englishTexts[text.replaceAll(numberPattern, '#')];
  if (textWithNumbers == null) return text;

  var result = textWithNumbers;
  for (final number in numbers) {
    result = result.replaceFirst('#', number);
  }
  return result;
}
