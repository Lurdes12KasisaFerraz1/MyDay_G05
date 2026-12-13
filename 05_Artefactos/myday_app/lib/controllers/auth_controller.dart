import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/myday_api.dart';
import '../models/auth_session.dart';
import '../models/photo_choice.dart';
import '../models/user.dart';
import '../utils/app_exception.dart';
import '../utils/app_images.dart';

/// Sessão do utilizador: entrar, criar conta, convidado, sair e recuperar a
/// palavra-passe. Tudo é confirmado pela API na base de dados.
///
/// Com "Manter sessão iniciada", o token da sessão fica guardado no telemóvel
/// (shared_preferences): ao abrir a app outra vez, [restoreSession] entra sem
/// pedir a palavra-passe.
class AuthController extends ChangeNotifier {
  AuthController(this._api) {
    _api.onSessionExpired = _onSessionExpired;
  }

  /// Chave do token no armazenamento do telemóvel.
  static const String tokenKey = 'sessao_token';

  /// Igual à API: à 3.ª palavra-passe errada a conta fica bloqueada (uti_tentativas).
  static const int maxLoginAttempts = 3;

  final MyDayApi _api;

  User? _currentUser;

  /// Fica true quando a API diz que a sessão terminou (token expirado).
  bool _sessionExpired = false;

  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isGuest => _currentUser?.isGuest ?? false;
  bool get isAdmin => _currentUser?.isAdmin ?? false;

  /// Ao abrir a app: se houver um token guardado e a API ainda o aceitar
  /// (GET /auth/eu), a sessão continua. Devolve true se entrou.
  Future<bool> restoreSession() async {
    final String? saved;
    try {
      final prefs = await SharedPreferences.getInstance();
      saved = prefs.getString(tokenKey);
    } catch (_) {
      return false;
    }
    if (saved == null) return false;

    _api.token = saved;
    try {
      _currentUser = await _api.fetchCurrentUser();
      notifyListeners();
      return true;
    } on AppException {
      // Token expirado: _onSessionExpired já o apagou. Sem ligação ao
      // servidor, o token fica guardado para a próxima vez.
      _api.token = null;
      return false;
    }
  }

  /// Diz uma única vez se a sessão terminou sozinha (para a app abrir o Entrar
  /// e avisar). Depois de lido volta a false.
  bool takeSessionExpired() {
    final expired = _sessionExpired;
    _sessionExpired = false;
    return expired;
  }

  /// A API confirma o email e a palavra-passe na base de dados (e conta as
  /// tentativas falhadas). Se estiverem certos, a sessão começa logo.
  /// Com [keepSession] (caixa "Manter sessão iniciada") o token fica guardado
  /// no telemóvel; sem ela, a sessão acaba quando a app fecha.
  Future<User> login(String email, String password,
      {bool keepSession = false}) async {
    final AuthSession session;
    try {
      session = await _api.login(email, password);
    } on AppException catch (error) {
      throw AppException(error.message, title: 'Não foi possível entrar');
    }
    _startSession(session, keepSession: keepSession);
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
      throw AppException(error.message,
          title: 'Não foi possível criar a conta');
    }
    _startSession(session);
    return session.user;
  }

  /// Muda a palavra-passe na base de dados (também desbloqueia a conta).
  Future<void> resetPassword(String email, String newPassword) async {
    try {
      await _api.resetPassword(
          email: email.trim().toLowerCase(), password: newPassword);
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

  /// Muda o nome, o curso e a instituição. O email não muda (é o que se usa
  /// para entrar). Os contadores e a foto ficam como estavam.
  Future<User> updateProfile(
      {required String name,
      required String course,
      required String institution}) async {
    final user = _currentUser;
    if (user == null || user.isGuest) {
      throw const AppException('Precisas de uma conta para editar o perfil.',
          title: 'Sem conta');
    }
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const AppException('Escreve o teu nome.', title: 'Falta o nome');
    }
    try {
      final updated = await _api.updateProfile(
        name: cleanName,
        course: course.trim(),
        institution: institution.trim(),
      );
      updated
        ..entriesCount = user.entriesCount
        ..followers = user.followers
        ..following = user.following
        ..photoUrl = user.photoUrl;
      _currentUser = updated;
      notifyListeners();
      return updated;
    } on AppException catch (error) {
      throw AppException(error.message, title: 'Não foi possível guardar');
    }
  }

  /// Muda a palavra-passe com a sessão iniciada. A API confirma a atual.
  Future<void> changePassword(
      {required String current, required String newPassword}) async {
    if (newPassword.length < 8) {
      throw const AppException(
          'A nova palavra-passe tem de ter pelo menos 8 caracteres.',
          title: 'Palavra-passe curta');
    }
    if (newPassword == current) {
      throw const AppException(
          'A nova palavra-passe tem de ser diferente da atual.',
          title: 'Palavra-passe igual');
    }
    try {
      await _api.changePassword(current: current, newPassword: newPassword);
    } on AppException catch (error) {
      throw AppException(error.message, title: 'Não foi possível mudar');
    }
  }

  /// Muda a foto de perfil (tirada com a câmara ou escolhida da galeria).
  Future<void> changePhoto(PhotoChoice photo) async {
    final user = _currentUser;
    final bytes = photo.bytes;
    if (user == null || user.isGuest || bytes == null) return;
    final updated =
        await _api.changeProfilePhoto(bytes, photo.extension ?? 'jpg');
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
    _forgetToken();
    notifyListeners();
  }

  void _startSession(AuthSession session, {bool keepSession = false}) {
    _api.token = session.token;
    _currentUser = session.user;
    _sessionExpired = false;
    if (keepSession) {
      _saveToken(session.token);
    } else {
      // Pode haver um token antigo guardado: deixa de valer.
      _forgetToken();
    }
    notifyListeners();
  }

  /// A API respondeu 401: o token expirou ou a conta já não existe.
  /// Ao abrir a app ainda não há sessão, por isso só se apaga o token.
  void _onSessionExpired() {
    if (_currentUser == null) {
      _forgetToken();
      return;
    }
    _sessionExpired = true;
    logout();
  }

  /// Guardar e apagar o token fazem-se um de cada vez, pela ordem em que
  /// foram pedidos (entrar e sair logo a seguir nunca deixa o token guardado).
  Future<void> _storageTask = Future<void>.value();

  /// Fica completo quando o token já foi guardado ou apagado (usado nos testes).
  Future<void> get storageDone => _storageTask;

  void _saveToken(String token) =>
      _writeToken((prefs) => prefs.setString(tokenKey, token));

  void _forgetToken() => _writeToken((prefs) => prefs.remove(tokenKey));

  void _writeToken(Future<bool> Function(SharedPreferences prefs) write) {
    _storageTask = _storageTask.then((_) async {
      try {
        await write(await SharedPreferences.getInstance());
      } catch (_) {
        // Sem armazenamento: a sessão vale só até fechar a app.
      }
    });
  }
}
