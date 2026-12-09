import 'user.dart';

/// Sessão devolvida pela API ao entrar ou criar conta.
class AuthSession {
  const AuthSession({required this.token, required this.user});

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      token: json['token'] as String,
      user: User.fromJson(json['utilizador'] as Map<String, dynamic>),
    );
  }

  final String token;
  final User user;
}
