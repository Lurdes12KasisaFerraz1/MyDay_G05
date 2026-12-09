import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Línguas que se podem escolher. Por agora a app só está traduzida em
/// português de Portugal ([isTranslated]).
enum AppLanguage {
  ptPT('PT', 'Português (Portugal)', 'Português', isTranslated: true),
  ptBR('BR', 'Português (Brasil)', 'Português'),
  en('EN', 'English', 'Inglês'),
  es('ES', 'Español', 'Espanhol'),
  fr('FR', 'Français', 'Francês');

  const AppLanguage(this.code, this.nativeName, this.portugueseName, {this.isTranslated = false});

  final String code;
  final String nativeName;
  final String portugueseName;
  final bool isTranslated;
}

/// Definições do perfil (língua, localização, microfone e lembretes).
/// Ficam guardadas no telemóvel (shared_preferences), por isso mantêm-se
/// quando a app fecha.
class SettingsController extends ChangeNotifier {
  static const String _languageKey = 'lingua';
  static const String _locationKey = 'localizacao';
  static const String _microphoneKey = 'microfone';
  static const String _remindersKey = 'lembretes';

  AppLanguage _language = AppLanguage.ptPT;
  bool _locationEnabled = true;
  bool _microphoneEnabled = false;
  bool _remindersEnabled = true;

  AppLanguage get language => _language;
  bool get locationEnabled => _locationEnabled;
  bool get microphoneEnabled => _microphoneEnabled;
  bool get remindersEnabled => _remindersEnabled;

  /// Lê as definições guardadas (ao abrir a app).
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_languageKey);
      // Só as línguas já traduzidas; uma escolha antiga de outra volta ao português.
      _language = AppLanguage.values.firstWhere(
        (l) => l.code == code && l.isTranslated,
        orElse: () => AppLanguage.ptPT,
      );
      _locationEnabled = prefs.getBool(_locationKey) ?? true;
      _microphoneEnabled = prefs.getBool(_microphoneKey) ?? false;
      _remindersEnabled = prefs.getBool(_remindersKey) ?? true;
      notifyListeners();
    } catch (_) {
      // Sem acesso ao armazenamento: ficam os valores por omissão.
    }
  }

  void setLanguage(AppLanguage language) {
    _language = language;
    notifyListeners();
    _save((prefs) => prefs.setString(_languageKey, language.code));
  }

  void setLocation(bool value) {
    _locationEnabled = value;
    notifyListeners();
    _save((prefs) => prefs.setBool(_locationKey, value));
  }

  void setMicrophone(bool value) {
    _microphoneEnabled = value;
    notifyListeners();
    _save((prefs) => prefs.setBool(_microphoneKey, value));
  }

  void setReminders(bool value) {
    _remindersEnabled = value;
    notifyListeners();
    _save((prefs) => prefs.setBool(_remindersKey, value));
  }

  Future<void> _save(Future<bool> Function(SharedPreferences prefs) write) async {
    try {
      await write(await SharedPreferences.getInstance());
    } catch (_) {
      // Se não der para guardar, a definição vale só até fechar a app.
    }
  }
}
