import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/myday_api.dart';
import '../models/group_message.dart';
import '../models/message.dart';
import '../models/user.dart';
import '../utils/app_exception.dart';
import '../utils/text_search.dart';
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
      final results =
          await Future.wait([_api.fetchMessages(), _api.fetchPeople()]);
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
          messages.where((m) => !m.isRead).length !=
              _messages.where((m) => !m.isRead).length;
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
    _groupLastSeen.clear();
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
          lastMessage:
              messages.reduce((a, b) => a.sentAt.isAfter(b.sentAt) ? a : b),
          unread: messages.where((m) => !m.isFrom(me) && !m.isRead).length,
        ),
    ];
    result.sort((a, b) => b.lastMessage.sentAt.compareTo(a.lastMessage.sentAt));
    return result;
  }

  /// Mensagens por ler: das conversas privadas e dos grupos (o ponto vermelho).
  int get unreadCount {
    final private = conversations.fold(
        0, (total, conversation) => total + conversation.unread);
    final groups = _groupMessages.keys
        .fold(0, (total, groupId) => total + groupUnread(groupId));
    return private + groups;
  }

  /// Pessoas a quem se pode escrever: todas as contas exceto a própria.
  List<User> get contacts {
    final me = _me;
    return _people
        .where((user) => me == null || !user.isSamePerson(me))
        .toList();
  }

  /// Pessoas cujo nome, curso ou instituição contêm [query] (Pesquisa).
  List<User> searchContacts(String query) {
    return contacts
        .where((user) => TextSearch.matches(query, [user.name, user.course]))
        .toList();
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

    final unread = _messages
        .where((m) =>
            m.contact.isSamePerson(contact) && !m.isFrom(me) && !m.isRead)
        .toList();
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
      throw const AppException('Precisas de uma conta para enviar mensagens.',
          title: 'Sem conta');
    }
    if (content.isEmpty) return;
    if (content.length > maxLength) {
      throw const AppException(
          'A mensagem pode ter no máximo $maxLength caracteres.',
          title: 'Mensagem demasiado longa');
    }
    final contactId = contact.id;
    if (contactId == null) {
      throw const AppException('Esta pessoa não existe na base de dados.');
    }

    _messages = await _api.sendMessage(contactId, content);
    notifyListeners();
  }

  // ---------- Conversa dos grupos ----------

  /// Mensagens de cada grupo já carregadas (id do grupo → mensagens).
  final Map<int, List<GroupMessage>> _groupMessages = {};

  /// Última mensagem que vi em cada grupo (id do grupo → id da mensagem).
  /// Fica guardada no telemóvel, porque cada membro lê em alturas diferentes.
  final Map<int, int> _groupLastSeen = {};

  List<GroupMessage> groupMessages(int groupId) =>
      _groupMessages[groupId] ?? const [];

  /// Última mensagem do grupo, para a lista das Mensagens (null se não houver).
  GroupMessage? lastGroupMessage(int groupId) {
    final messages = groupMessages(groupId);
    return messages.isEmpty ? null : messages.last;
  }

  // Chave no telemóvel, por conta: "grupo_visto_<utilizador>_<grupo>".
  String _seenKey(int groupId) => 'grupo_visto_${_me?.id}_$groupId';

  /// Mensagens do grupo escritas por outros depois da última que vi.
  int groupUnread(int groupId) {
    final me = _me;
    final seen = _groupLastSeen[groupId] ?? 0;
    return groupMessages(groupId)
        .where((message) =>
            message.id > seen &&
            (me == null || !message.author.isSamePerson(me)))
        .length;
  }

  /// Marca a conversa do grupo como vista (até à última mensagem).
  Future<void> markGroupAsRead(int groupId) async {
    final messages = groupMessages(groupId);
    if (messages.isEmpty || _groupLastSeen[groupId] == messages.last.id) return;
    _groupLastSeen[groupId] = messages.last.id;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_seenKey(groupId), messages.last.id);
    } catch (_) {
      // Se não der para guardar, fica vista só até fechar a app.
    }
  }

  /// Procura mensagens novas nos grupos indicados (os grupos de quem tem a sessão).
  Future<void> refreshGroups(List<int> groupIds) async {
    final me = _me;
    if (me == null || me.isGuest) return;
    for (final groupId in groupIds) {
      try {
        if (!_groupLastSeen.containsKey(groupId)) {
          final prefs = await SharedPreferences.getInstance();
          final seen = prefs.getInt(_seenKey(groupId));
          if (seen != null) _groupLastSeen[groupId] = seen;
        }
        await loadGroupMessages(groupId);
      } catch (_) {
        // Sem ligação: tenta outra vez na próxima.
      }
    }
  }

  /// Vai buscar a conversa do grupo. Só avisa os ecrãs se chegou algo novo.
  Future<void> loadGroupMessages(int groupId) async {
    final messages = await _api.fetchGroupMessages(groupId);
    final changed = messages.length != groupMessages(groupId).length;
    _groupMessages[groupId] = messages;
    if (changed) notifyListeners();
  }

  /// Apaga uma mensagem privada que enviei (sai para as duas pessoas).
  Future<void> deleteMessage(Message message) async {
    final me = _me;
    if (me == null || message.senderId != me.id) {
      throw const AppException('Só podes apagar as mensagens que enviaste.',
          title: 'Sem permissão');
    }
    _messages = await _api.deleteMessage(message.id);
    notifyListeners();
  }

  /// Apaga uma mensagem da conversa do grupo (a API confirma que é minha ou
  /// que sou o dono do grupo).
  Future<void> deleteGroupMessage(int groupId, GroupMessage message) async {
    await _api.deleteGroupMessage(groupId, message.id);
    _groupMessages[groupId] = [
      for (final current in groupMessages(groupId))
        if (current.id != message.id) current,
    ];
    notifyListeners();
  }

  Future<void> sendToGroup(int groupId, String text) async {
    final content = text.trim();
    if (content.isEmpty) return;
    if (content.length > maxLength) {
      throw const AppException(
          'A mensagem pode ter no máximo $maxLength caracteres.',
          title: 'Mensagem demasiado longa');
    }
    _groupMessages[groupId] = await _api.sendGroupMessage(groupId, content);
    notifyListeners();
  }
}
