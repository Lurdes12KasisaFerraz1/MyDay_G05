import 'package:flutter/foundation.dart';

import '../data/myday_api.dart';
import '../models/auth_session.dart';
import '../models/photo_choice.dart';
import '../models/user.dart';
import '../utils/app_exception.dart';
import '../utils/app_images.dart';

/// Sessão do utilizador: entrar, criar conta, convidado, sair e recuperar a
/// palavra-passe. Tudo é confirmado pela API na base de dados.
class AuthController extends ChangeNotifier {
  AuthController(this._api);

  /// Igual à API: à 3.ª palavra-passe errada a conta fica bloqueada (uti_tentativas).
  static const int maxLoginAttempts = 3;

  final MyDayApi _api;

  User? _currentUser;

  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isGuest => _currentUser?.isGuest ?? false;
  bool get isAdmin => _currentUser?.isAdmin ?? false;

  /// A API confirma o email e a palavra-passe na base de dados (e conta as
  /// tentativas falhadas). Se estiverem certos, a sessão começa logo.
  Future<User> login(String email, String password) async {
    final AuthSession session;
    try {
      session = await _api.login(email, password);
    } on AppException catch (error) {
      throw AppException(error.message, title: 'Não foi possível entrar');
    }
    _startSession(session);
    return session.user;
  }

  /// Cria a conta na base de dados e entra logo com ela.
  Future<User> register({
    required String name,
    required String email,
    required String password,
    required String course,
  }) async {
    final AuthSession session;
    try {
      session = await _api.register(
        name: name.trim(),
        email: email.trim().toLowerCase(),
        password: password,
        course: course,
      );
    } on AppException catch (error) {
      throw AppException(error.message, title: 'Não foi possível criar a conta');
    }
    _startSession(session);
    return session.user;
  }

  /// Muda a palavra-passe na base de dados (também desbloqueia a conta).
  Future<void> resetPassword(String email, String newPassword) async {
    try {
      await _api.resetPassword(email: email.trim().toLowerCase(), password: newPassword);
    } on AppException catch (error) {
      throw AppException(error.message, title: 'Não foi possível recuperar');
    }
  }

  /// Atualiza os contadores do perfil (registos, seguidores, a seguir).
  Future<void> refreshProfile() async {
    final user = _currentUser;
    final id = user?.id;
    if (user == null || id == null || user.isGuest || user.isAdmin) return;
    try {
      final stats = await _api.fetchProfileStats(id);
      user
        ..entriesCount = stats.entries
        ..followers = stats.followers
        ..following = stats.following;
      notifyListeners();
    } on AppException {
      // Sem ligação: ficam os números anteriores.
    }
  }

  /// Muda a foto de perfil (tirada com a câmara ou escolhida da galeria).
  Future<void> changePhoto(PhotoChoice photo) async {
    final user = _currentUser;
    final bytes = photo.bytes;
    if (user == null || user.isGuest || bytes == null) return;
    final updated = await _api.changeProfilePhoto(bytes, photo.extension ?? 'jpg');
    user.photoUrl = updated.photoUrl;
    notifyListeners();
  }

  /// Tira a foto de perfil: volta a aparecer as iniciais do nome.
  Future<void> removePhoto() async {
    final user = _currentUser;
    if (user == null || user.isGuest) return;
    await _api.removeProfilePhoto();
    user.photoUrl = null;
    notifyListeners();
  }

  /// Entra sem conta: pode explorar a app, mas não guarda registos nem comenta.
  void continueAsGuest() {
    _api.token = null;
    _currentUser = User(
      name: 'Convidado',
      email: 'convidado@myday.pt',
      course: 'Sem conta',
      avatarPath: AppImages.logoIcon,
      role: UserRole.guest,
    );
    notifyListeners();
  }

  /// Apaga a conta na base de dados e termina a sessão.
  Future<void> deleteAccount() async {
    await _api.deleteAccount();
    logout();
  }

  void logout() {
    _api.token = null;
    _currentUser = null;
    notifyListeners();
  }

  void _startSession(AuthSession session) {
    _api.token = session.token;
    _currentUser = session.user;
    notifyListeners();
  }
}
