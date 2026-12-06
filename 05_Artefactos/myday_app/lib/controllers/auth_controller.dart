import 'package:flutter/foundation.dart';

import '../data/myday_api.dart';
import '../models/enums.dart';
import '../models/user.dart';
import '../services/verification_service.dart';
import '../utils/app_exception.dart';
import '../utils/app_images.dart';

/// Código enviado ao utilizador e que ainda falta confirmar.
class PendingVerification {
  const PendingVerification({
    required this.purpose,
    required this.user,
    required this.channel,
    required this.demoCode,
    this.token,
    this.password,
  });

  final VerificationPurpose purpose;
  final User user;
  final VerificationChannel channel;

  /// Só existe porque ainda não há envio real de emails e SMS.
  final String demoCode;

  /// Sessão já aceite pela API (login), que só passa a valer depois do código.
  final String? token;

  /// Palavra-passe escolhida no registo (só fica aqui até a conta ser criada).
  final String? password;

  String get destination {
    return switch (channel) {
      VerificationChannel.email => _maskEmail(user.email),
      VerificationChannel.sms => '*** *** ${user.phone.substring(user.phone.length - 3)}',
    };
  }

  static String _maskEmail(String email) {
    final at = email.indexOf('@');
    return '${email[0]}***${email.substring(at)}';
  }
}

class AuthController extends ChangeNotifier {
  AuthController(this._verificationService, this._api);

  /// Igual à API: à 3.ª palavra-passe errada a conta fica bloqueada (uti_tentativas).
  static const int maxLoginAttempts = 3;

  final VerificationService _verificationService;
  final MyDayApi _api;

  User? _currentUser;
  PendingVerification? _pending;

  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isGuest => _currentUser?.isGuest ?? false;
  PendingVerification? get pendingVerification => _pending;

  /// Primeiro passo do login: a API confirma o email e a palavra-passe na
  /// base de dados e conta as tentativas falhadas. Depois envia-se o código
  /// do segundo fator.
  Future<void> startLogin(String email, String password) async {
    final AuthSession session;
    try {
      session = await _api.login(email, password);
    } on AppException catch (error) {
      throw AppException(error.message, title: 'Não foi possível entrar');
    }
    _sendCode(VerificationPurpose.login, session.user, VerificationChannel.email, token: session.token);
  }

  /// Primeiro passo do registo: a conta só é criada na base de dados depois
  /// de confirmar o código.
  void startRegistration({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String course,
    required VerificationChannel channel,
  }) {
    final user = User(
      name: name.trim(),
      email: email.trim().toLowerCase(),
      phone: phone.replaceAll(' ', ''),
      course: course,
    );
    _sendCode(VerificationPurpose.signup, user, channel, password: password);
  }

  void resendCode(VerificationChannel channel) {
    final pending = _pending;
    if (pending == null) return;
    _sendCode(pending.purpose, pending.user, channel, token: pending.token, password: pending.password);
  }

  /// Confirma o código do registo ou do login e inicia a sessão.
  Future<void> confirmCode(String code) async {
    final pending = _pending;
    if (pending == null) {
      throw const AppException('O pedido expirou. Volta a começar.');
    }

    final isValid = _verificationService.verify(purpose: pending.purpose, email: pending.user.email, code: code);
    if (!isValid) {
      if (pending.purpose == VerificationPurpose.login) {
        pending.user.failedLoginAttempts++;
        if (pending.user.failedLoginAttempts >= maxLoginAttempts) {
          _pending = null;
          throw const AppException(
            'Erraste o código $maxLoginAttempts vezes. Volta a entrar para receberes um código novo.',
            title: 'Código inválido',
          );
        }
      }
      throw const AppException('O código está errado ou já expirou.', title: 'Código inválido');
    }

    var user = pending.user;
    var token = pending.token;
    if (pending.purpose == VerificationPurpose.signup) {
      final AuthSession session;
      try {
        session = await _api.register(
          name: user.name,
          email: user.email,
          password: pending.password ?? '',
          course: user.course,
        );
      } on AppException catch (error) {
        _pending = null;
        throw AppException(error.message, title: 'Não foi possível criar a conta');
      }
      user = session.user;
      token = session.token;
    }

    user.failedLoginAttempts = 0;
    _api.token = token;
    _currentUser = user;
    _pending = null;
    notifyListeners();
  }

  /// Pede à API o código para mudar a palavra-passe. Ainda não há envio de
  /// emails, por isso o código aparece no ecrã (modo demonstração).
  Future<void> requestPasswordReset(String email) async {
    final normalized = email.trim().toLowerCase();
    final String code;
    try {
      code = await _api.requestPasswordReset(normalized);
    } on AppException catch (error) {
      throw AppException(error.message, title: 'Não foi possível recuperar');
    }
    _pending = PendingVerification(
      purpose: VerificationPurpose.passwordReset,
      user: User(name: '', email: normalized, course: ''),
      channel: VerificationChannel.email,
      demoCode: code,
    );
    notifyListeners();
  }

  /// Muda a palavra-passe na base de dados (também desbloqueia a conta).
  Future<void> resetPassword(String code, String newPassword) async {
    final pending = _pending;
    if (pending == null || pending.purpose != VerificationPurpose.passwordReset) {
      throw const AppException('O pedido expirou. Pede um novo código.');
    }
    try {
      await _api.confirmPasswordReset(email: pending.user.email, code: code, password: newPassword);
    } on AppException catch (error) {
      throw AppException(error.message, title: 'Código inválido');
    }
    _pending = null;
    notifyListeners();
  }

  /// Atualiza os contadores do perfil (registos, seguidores, a seguir).
  Future<void> refreshProfile() async {
    final user = _currentUser;
    final id = user?.id;
    if (user == null || id == null || user.isGuest) return;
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
    _pending = null;
    notifyListeners();
  }

  void logout() {
    _api.token = null;
    _currentUser = null;
    _pending = null;
    notifyListeners();
  }

  void _sendCode(
    VerificationPurpose purpose,
    User user,
    VerificationChannel channel, {
    String? token,
    String? password,
  }) {
    final code = _verificationService.send(purpose: purpose, email: user.email, channel: channel);
    _pending = PendingVerification(
      purpose: purpose,
      user: user,
      channel: channel,
      demoCode: code,
      token: token,
      password: password,
    );
    notifyListeners();
  }
}
