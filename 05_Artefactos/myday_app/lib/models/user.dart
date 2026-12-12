import '../utils/translations.dart';

class User {
  User({
    this.id,
    required this.name,
    required this.email,
    this.password = '',
    this.phone = '',
    required this.course,
    this.courseName,
    this.institution,
    this.avatarPath,
    this.photoUrl,
    this.entriesCount = 0,
    this.followers = 0,
    this.following = 0,
    this.role = UserRole.student,
    this.createdAt,
    this.iFollow = false,
    this.followsMe = false,
  });

  /// Serve para a conta completa (login) e para os dados públicos de uma
  /// pessoa (autor, membro, contacto), que não trazem email.
  factory User.fromJson(Map<String, dynamic> json) {
    final course = [json['curso'], json['instituicao']].whereType<String>().join(' · ');
    return User(
      id: json['id'] as int?,
      name: json['nome'] as String? ?? 'Utilizador',
      email: json['email'] as String? ?? '',
      course: course.isEmpty ? 'Sem curso indicado' : course,
      courseName: json['curso'] as String?,
      institution: json['instituicao'] as String?,
      photoUrl: json['foto'] as String?,
      role: json['admin'] == true ? UserRole.admin : UserRole.student,
      createdAt: DateTime.tryParse(json['dataCriacao'] as String? ?? ''),
      entriesCount: json['registos'] as int? ?? 0,
      followers: json['seguidores'] as int? ?? 0,
      following: json['aSeguir'] as int? ?? 0,
      iFollow: json['sigo'] == true,
      followsMe: json['segueMe'] == true,
    );
  }

  /// uti_id na base de dados (null nos utilizadores de exemplo e no convidado).
  int? id;
  final String name;
  final String email;
  String password;
  final String phone;
  final String course;

  /// Curso (uti_curso) e instituição (uti_instituicao) em separado, para o
  /// formulário de editar o perfil. [course] junta os dois para mostrar.
  final String? courseName;
  final String? institution;
  /// Imagem da app (só o convidado usa o logótipo).
  final String? avatarPath;

  /// Foto que vem da API (uti_foto), por exemplo "/uploads/fotos/diogomartins.jpg".
  /// Sem foto, a app mostra as iniciais. Muda quando a pessoa troca a foto no Perfil.
  String? photoUrl;
  final UserRole role;

  /// Data em que a conta foi criada (uti_dt_criacao).
  final DateTime? createdAt;
  int entriesCount;
  int followers;
  int following;

  /// Se o utilizador com sessão segue esta pessoa (sigo, na API).
  bool iFollow;

  /// Se esta pessoa segue o utilizador com sessão (segueMe, na API).
  bool followsMe;

  /// Tentativas de login falhadas seguidas (uti_tentativas). Volta a 0 quando entra.
  int failedLoginAttempts = 0;

  String get firstName => name.split(' ').first;

  /// "Diogo Martins" → "DM".
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first[0];
    return parts.length == 1 ? first.toUpperCase() : (first + parts.last[0]).toUpperCase();
  }

  /// Duas contas são a mesma pessoa se tiverem o mesmo id da base de dados.
  bool isSamePerson(User other) => identical(this, other) || (id != null && id == other.id);
  bool get isAdmin => role == UserRole.admin;
  bool get isGuest => role == UserRole.guest;
}

enum UserRole {
  student('Estudante'),
  admin('Administrador'),
  guest('Convidado');

  const UserRole(this.portugueseLabel);

  /// Nome em português; [label] devolve-o na língua da app.
  final String portugueseLabel;

  String get label => tr(portugueseLabel);
}
