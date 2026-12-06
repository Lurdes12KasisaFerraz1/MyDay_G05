import 'package:flutter/foundation.dart';

import '../data/myday_api.dart';
import '../models/challenge.dart';
import '../models/enums.dart';
import '../models/user.dart';
import '../utils/app_exception.dart';
import 'auth_controller.dart';

/// Ecrã de administração: totais da base de dados, contas bloqueadas,
/// desafios e utilizadores recentes. Tudo vem da API.
class AdminController extends ChangeNotifier {
  AdminController(this._api, this._authController);

  final MyDayApi _api;
  final AuthController _authController;

  AdminSummary? _summary;
  List<User> _users = [];
  List<Challenge> _challenges = [];
  LoadStatus _status = LoadStatus.idle;
  String? _errorMessage;

  LoadStatus get status => _status;
  String? get errorMessage => _errorMessage;
  AdminSummary? get summary => _summary;
  List<Challenge> get challenges => List.unmodifiable(_challenges);

  /// Todas as contas exceto a de quem está a administrar.
  List<User> get users {
    final me = _authController.currentUser?.id;
    return _users.where((user) => user.id != me).toList();
  }

  List<User> get lockedUsers => users.where(isLocked).toList();

  /// As contas mais recentes primeiro.
  List<User> get recentUsers {
    final sorted = [...users]
      ..sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
    return sorted;
  }

  bool isLocked(User user) => user.failedLoginAttempts >= AuthController.maxLoginAttempts;

  void _requireAdmin() {
    if (!(_authController.currentUser?.isAdmin ?? false)) {
      throw const AppException('Só um administrador pode fazer isto.', title: 'Sem permissão');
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
    if (id == null) throw const AppException('Esta conta não existe na base de dados.');
    await _api.unlockUser(id);
    user.failedLoginAttempts = 0;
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
      throw const AppException('Dá um título ao desafio.', title: 'Falta o título');
    }
    if (end.isBefore(start)) {
      throw const AppException('O fim tem de ser depois do início.', title: 'Datas inválidas');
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

  /// Ao terminar a sessão, nada do administrador fica em memória.
  void clear() {
    _summary = null;
    _users = [];
    _challenges = [];
    _status = LoadStatus.idle;
    notifyListeners();
  }
}
