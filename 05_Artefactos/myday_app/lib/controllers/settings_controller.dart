import 'package:flutter/foundation.dart';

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

class SettingsController extends ChangeNotifier {
  AppLanguage _language = AppLanguage.ptPT;

  AppLanguage get language => _language;

  void setLanguage(AppLanguage language) {
    _language = language;
    notifyListeners();
  }

  bool _locationEnabled = true;
  bool _microphoneEnabled = false;
  bool _remindersEnabled = true;

  bool get locationEnabled => _locationEnabled;
  bool get microphoneEnabled => _microphoneEnabled;
  bool get remindersEnabled => _remindersEnabled;

  void setLocation(bool value) {
    _locationEnabled = value;
    notifyListeners();
  }

  void setMicrophone(bool value) {
    _microphoneEnabled = value;
    notifyListeners();
  }

  void setReminders(bool value) {
    _remindersEnabled = value;
    notifyListeners();
  }
}
