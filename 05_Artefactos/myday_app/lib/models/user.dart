import 'enums.dart';

class User {
  User({
    this.id,
    required this.name,
    required this.email,
    this.password = '',
    this.phone = '',
    required this.course,
    required this.avatarPath,
    this.entriesCount = 0,
    this.followers = 0,
    this.following = 0,
    this.role = UserRole.student,
    this.createdAt,
  });

  /// uti_id na base de dados (null nos utilizadores de exemplo e no convidado).
  int? id;
  final String name;
  final String email;
  String password;
  final String phone;
  final String course;
  final String avatarPath;
  final UserRole role;

  /// Data em que a conta foi criada (uti_dt_criacao).
  final DateTime? createdAt;
  int entriesCount;
  int followers;
  int following;

  /// Tentativas de login falhadas seguidas (uti_tentativas). Volta a 0 quando entra.
  int failedLoginAttempts = 0;

  String get firstName => name.split(' ').first;
  bool get isAdmin => role == UserRole.admin;
  bool get isGuest => role == UserRole.guest;
}
