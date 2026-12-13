import 'package:flutter/foundation.dart';

import '../data/myday_api.dart';
import '../models/admin_summary.dart';
import '../models/challenge.dart';
import '../models/discipline.dart';
import '../models/follower_stats.dart';
import '../models/post.dart';
import '../models/user.dart';
import '../utils/app_exception.dart';
import 'auth_controller.dart';
import 'load_status.dart';

/// Área do administrador: totais da base de dados, contas (bloquear e
/// desbloquear), desafios e moderação das publicações. Tudo vem da API.
class AdminController extends ChangeNotifier {
  AdminController(this._api, this._authController);

  final MyDayApi _api;
  final AuthController _authController;

  AdminSummary? _summary;
  FollowerStats? _followerStats;
  List<User> _users = [];
  List<Challenge> _challenges = [];
  List<Discipline> _disciplines = [];
  List<Post> _posts = [];
  String _search = '';
  LoadStatus _status = LoadStatus.idle;
  String? _errorMessage;

  LoadStatus get status => _status;
  String? get errorMessage => _errorMessage;
  AdminSummary? get summary => _summary;

  /// Estatística dos seguidores (tabela de frequências e medidas).
  FollowerStats? get followerStats => _followerStats;
  List<Challenge> get challenges => List.unmodifiable(_challenges);
  List<Discipline> get disciplines => List.unmodifiable(_disciplines);

  /// Publicações recentes (públicas e "só amigos") para moderar.
  List<Post> get posts => List.unmodifiable(_posts);

  String get searchText => _search;

  void search(String text) {
    _search = text.trim().toLowerCase();
    notifyListeners();
  }

  /// Contas pela pesquisa (nome, email ou curso), as mais recentes primeiro.
  List<User> get filteredUsers {
    if (_search.isEmpty) return recentUsers;
    return recentUsers
        .where((user) => '${user.name} ${user.email} ${user.course}'
            .toLowerCase()
            .contains(_search))
        .toList();
  }

  /// Todas as contas exceto a de quem está a administrar.
  List<User> get users {
    final me = _authController.currentUser?.id;
    return _users.where((user) => user.id != me).toList();
  }

  List<User> get lockedUsers => users.where(isLocked).toList();

  /// As contas mais recentes primeiro.
  List<User> get recentUsers {
    final sorted = [...users]..sort((a, b) =>
        (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
    return sorted;
  }

  bool isLocked(User user) =>
      user.failedLoginAttempts >= AuthController.maxLoginAttempts;

  void _requireAdmin() {
    if (!(_authController.currentUser?.isAdmin ?? false)) {
      throw const AppException('Só um administrador pode fazer isto.',
          title: 'Sem permissão');
    }
  }

  Future<void> load() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      _requireAdmin();
      _summary = await _api.fetchAdminSummary();
      _users = await _api.fetchUsers();
      _challenges = await _api.fetchChallenges();
      _disciplines = await _api.fetchDisciplines();
      _posts = await _api.fetchAdminPosts();
      _followerStats = await _api.fetchFollowerStats();
      _status = LoadStatus.success;
    } on AppException catch (error) {
      _errorMessage = error.message;
      _status = LoadStatus.error;
    }
    notifyListeners();
  }

  Future<void> unlockUser(User user) async {
    _requireAdmin();
    final id = user.id;
    if (id == null) {
      throw const AppException('Esta conta não existe na base de dados.');
    }
    await _api.unlockUser(id);
    user.failedLoginAttempts = 0;
    await _refreshSummary();
  }

  /// Bloqueia uma conta (a pessoa deixa de conseguir entrar até ser desbloqueada).
  Future<void> blockUser(User user) async {
    _requireAdmin();
    final id = user.id;
    if (id == null) {
      throw const AppException('Esta conta não existe na base de dados.');
    }
    if (user.isAdmin) {
      throw const AppException('Não é possível bloquear um administrador.',
          title: 'Sem permissão');
    }
    await _api.blockUser(id);
    user.failedLoginAttempts = AuthController.maxLoginAttempts;
    await _refreshSummary();
  }

  /// Remove uma publicação que não cumpre as regras (apaga a nota).
  Future<void> removePost(Post post) async {
    _requireAdmin();
    await _api.deleteEntry('${post.id}');
    _posts = _posts.where((item) => item.id != post.id).toList();
    await _refreshSummary();
  }

  Future<void> _refreshSummary() async {
    try {
      _summary = await _api.fetchAdminSummary();
    } on AppException {
      // Os totais ficam como estavam.
    }
    notifyListeners();
  }

  Future<Challenge> createChallenge({
    required String title,
    required String description,
    required DateTime start,
    required DateTime end,
  }) async {
    _requireAdmin();
    if (title.trim().isEmpty) {
      throw const AppException('Dá um título ao desafio.',
          title: 'Falta o título');
    }
    if (end.isBefore(start)) {
      throw const AppException('O fim tem de ser depois do início.',
          title: 'Datas inválidas');
    }
    final challenge = await _api.createChallenge(
      title: title.trim(),
      description: description.trim(),
      start: start,
      end: end,
    );
    _challenges = [challenge, ..._challenges];
    notifyListeners();
    return challenge;
  }

  /// Começa um desafio agendado, termina um ativo ou reabre um terminado.
  /// A API muda as datas, porque o estado é calculado a partir delas.
  Future<Challenge> changeChallengeStatus(
      Challenge challenge, ChallengeStatus newStatus) async {
    _requireAdmin();
    if (newStatus == ChallengeStatus.scheduled) {
      throw const AppException(
          'Um desafio só pode passar a ativo ou a terminado.',
          title: 'Estado inválido');
    }
    final apiStatus =
        newStatus == ChallengeStatus.active ? 'ativo' : 'terminado';
    final updated = await _api.changeChallengeStatus(challenge.id, apiStatus);
    _challenges = [
      for (final item in _challenges) item.id == updated.id ? updated : item,
    ];
    notifyListeners();
    await _refreshSummary();
    return updated;
  }

  /// Cria uma disciplina nova. Os estudantes passam a vê-la ao criar projetos.
  Future<Discipline> createDiscipline(
      {required String name, required String area}) async {
    _requireAdmin();
    if (name.trim().isEmpty) {
      throw const AppException('Dá um nome à disciplina.',
          title: 'Falta o nome');
    }
    final exists = _disciplines.any((discipline) =>
        discipline.name.toLowerCase() == name.trim().toLowerCase());
    if (exists) {
      throw const AppException('Já existe uma disciplina com este nome.',
          title: 'Disciplina repetida');
    }
    final discipline = await _api.createDiscipline(
        name: name.trim(), area: area.trim().isEmpty ? null : area.trim());
    _disciplines = [..._disciplines, discipline]
      ..sort((a, b) => a.name.compareTo(b.name));
    notifyListeners();
    return discipline;
  }

  /// Apaga uma disciplina. Se ainda tiver projetos, a API não deixa.
  Future<void> deleteDiscipline(Discipline discipline) async {
    _requireAdmin();
    if (discipline.projectsCount > 0) {
      throw const AppException(
        'Esta disciplina está a ser usada em projetos, por isso não pode ser apagada.',
        title: 'Disciplina em uso',
      );
    }
    await _api.deleteDiscipline(discipline.id);
    _disciplines =
        _disciplines.where((item) => item.id != discipline.id).toList();
    notifyListeners();
  }

  /// Ao terminar a sessão, nada do administrador fica em memória.
  void clear() {
    _summary = null;
    _followerStats = null;
    _users = [];
    _challenges = [];
    _disciplines = [];
    _posts = [];
    _search = '';
    _status = LoadStatus.idle;
    notifyListeners();
  }
}
