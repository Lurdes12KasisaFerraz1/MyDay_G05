import 'package:flutter/foundation.dart';

/// Endereço da API do MyDay (pasta 05_Artefactos/myday_api).
class ApiConfig {
  ApiConfig._();

  /// Permite outro endereço sem mudar o código:
  /// flutter run --dart-define=API_URL=http://192.168.1.10:3000
  static const String _customUrl = String.fromEnvironment('API_URL');

  static String get baseUrl {
    if (_customUrl.isNotEmpty) return _customUrl;
    // No emulador Android, "localhost" é o próprio emulador; o computador é 10.0.2.2.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:3000';
    return 'http://localhost:3000';
  }

  static const Duration timeout = Duration(seconds: 10);

  /// Enquanto o login ainda não usa a API, os projetos criados na app ficam
  /// em nome deste utilizador da base de dados (1 – Carla Sebastião).
  static const int demoUserId = 1;
}
