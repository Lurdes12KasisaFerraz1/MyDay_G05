import 'package:flutter/foundation.dart';

import '../data/myday_api.dart';
import '../models/group_message.dart';
import '../models/message.dart';
import '../models/user.dart';
import '../utils/app_exception.dart';
import 'auth_controller.dart';

/// Resumo de uma conversa para a lista de mensagens.
typedef Conversation = ({User contact, Message lastMessage, int unread});

/// Mensagens privadas (tabela mensagem) e pessoas a quem se pode escrever.
class MessageController extends ChangeNotifier {
  MessageController(this._api, this._authController);

  static const int maxLength = 1000;

  final MyDayApi _api;
  final AuthController _authController;

  List<Message> _messages = [];
  List<User> _people = [];

  User? get _me => _authController.currentUser;

  /// Carrega as mensagens e as pessoas. O convidado não tem mensagens.
  Future<void> load() async {
    final me = _me;
    if (me == null || me.isGuest || me.id == null) {
      _messages = [];
      _people = [];
      notifyListeners();
      return;
    }
    try {
      final results = await Future.wait([_api.fetchMessages(), _api.fetchPeople()]);
      _messages = results[0] as List<Message>;
      _people = results[1] as List<User>;
    } on AppException {
      // Sem ligação: a lista fica como estava.
    }
    notifyListeners();
  }

  /// Volta a pedir só as mensagens (mais leve do que load), para as novas
  /// aparecerem sem sair da app. Só avisa os ecrãs se algo mudou.
  Future<void> refresh() async {
    final me = _me;
    if (me == null || me.isGuest || me.id == null) return;
    try {
      final messages = await _api.fetchMessages();
      final changed = messages.length != _messages.length ||
          messages.where((m) => !m.isRead).length != _messages.where((m) => !m.isRead).length;
      _messages = messages;
      if (changed) notifyListeners();
    } on AppException {
      // Sem ligação: tenta outra vez na próxima.
    }
  }

  void clear() {
    _messages = [];
    _people = [];
    _groupMessages.clear();
    notifyListeners();
  }

  /// Conversas do utilizador atual, da mais recente para a mais antiga.
  List<Conversation> get conversations {
    final me = _me;
    if (me == null) return const [];

    final byContact = <int, List<Message>>{};
    for (final message in _messages) {
      final id = message.contact.id;
      if (id != null) byContact.putIfAbsent(id, () => []).add(message);
    }

    final result = [
      for (final messages in byContact.values)
        (
          contact: messages.last.contact,
          lastMessage: messages.reduce((a, b) => a.sentAt.isAfter(b.sentAt) ? a : b),
          unread: messages.where((m) => !m.isFrom(me) && !m.isRead).length,
        ),
    ];
    result.sort((a, b) => b.lastMessage.sentAt.compareTo(a.lastMessage.sentAt));
    return result;
  }

  int get unreadCount => conversations.fold(0, (total, conversation) => total + conversation.unread);

  /// Pessoas a quem se pode escrever: todas as contas exceto a própria.
  List<User> get contacts {
    final me = _me;
    return _people.where((user) => me == null || !user.isSamePerson(me)).toList();
  }

  List<Message> messagesWith(User contact) {
    return _messages.where((m) => m.contact.isSamePerson(contact)).toList()
      ..sort((a, b) => a.sentAt.compareTo(b.sentAt));
  }

  /// Marca como lidas as mensagens recebidas de [contact].
  Future<void> markAsRead(User contact) async {
    final me = _me;
    final contactId = contact.id;
    if (me == null || contactId == null) return;

    final unread = _messages.where((m) => m.contact.isSamePerson(contact) && !m.isFrom(me) && !m.isRead).toList();
    if (unread.isEmpty) return;
    final now = DateTime.now();
    for (final message in unread) {
      message.readAt = now;
    }
    notifyListeners();
    try {
      await _api.markMessagesRead(contactId);
    } on AppException {
      // Fica lida na app; na próxima vez que carregar volta a tentar.
    }
  }

  Future<void> send(User contact, String text) async {
    final me = _me;
    final content = text.trim();
    if (me == null || me.isGuest) {
      throw const AppException('Precisas de uma conta para enviar mensagens.', title: 'Sem conta');
    }
    if (content.isEmpty) return;
    if (content.length > maxLength) {
      throw const AppException('A mensagem pode ter no máximo $maxLength caracteres.', title: 'Mensagem demasiado longa');
    }
    final contactId = contact.id;
    if (contactId == null) throw const AppException('Esta pessoa não existe na base de dados.');

    _messages = await _api.sendMessage(contactId, content);
    notifyListeners();
  }

  // ---------- Conversa dos grupos ----------

  /// Mensagens de cada grupo já carregadas (id do grupo → mensagens).
  final Map<int, List<GroupMessage>> _groupMessages = {};

  List<GroupMessage> groupMessages(int groupId) => _groupMessages[groupId] ?? const [];

  /// Vai buscar a conversa do grupo. Só avisa os ecrãs se chegou algo novo.
  Future<void> loadGroupMessages(int groupId) async {
    final messages = await _api.fetchGroupMessages(groupId);
    final changed = messages.length != groupMessages(groupId).length;
    _groupMessages[groupId] = messages;
    if (changed) notifyListeners();
  }

  Future<void> sendToGroup(int groupId, String text) async {
    final content = text.trim();
    if (content.isEmpty) return;
    if (content.length > maxLength) {
      throw const AppException('A mensagem pode ter no máximo $maxLength caracteres.', title: 'Mensagem demasiado longa');
    }
    _groupMessages[groupId] = await _api.sendGroupMessage(groupId, content);
    notifyListeners();
  }
}
