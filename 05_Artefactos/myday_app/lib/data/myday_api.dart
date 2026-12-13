import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/admin_summary.dart';
import '../models/auth_session.dart';
import '../models/challenge.dart';
import '../models/comment.dart';
import '../models/discipline.dart';
import '../models/entry.dart';
import '../models/entry_visibility.dart';
import '../models/follower_stats.dart';
import '../models/group_message.dart';
import '../models/message.dart';
import '../models/photo_choice.dart';
import '../models/post.dart';
import '../models/project.dart';
import '../models/study_group.dart';
import '../models/user.dart';
import '../utils/app_exception.dart';
import 'api_config.dart';

/// Pedidos HTTP à API do MyDay. É o único sítio da app que fala com o
/// servidor. O JSON é convertido pelos próprios modelos (fromJson) e os erros
/// passam a [AppException].
class MyDayApi {
  MyDayApi({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _client;
  final String _baseUrl;

  /// Token da sessão (JWT). Vai no cabeçalho Authorization de todos os pedidos.
  String? token;

  /// Chamado quando a API responde 401 a um pedido com token: o token expirou
  /// (dura 8 horas) ou a conta já não existe. O AuthController termina a sessão.
  void Function()? onSessionExpired;

  Map<String, String> get _headers => {
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Map<String, String> get _jsonHeaders =>
      {..._headers, 'Content-Type': 'application/json; charset=utf-8'};

  // ---------- Contas (tabela utilizador) ----------

  /// Confirma o email e a palavra-passe na base de dados.
  Future<AuthSession> login(String email, String password) async {
    final body = jsonEncode({'email': email.trim(), 'password': password});
    final data = await _send(() =>
        _client.post(_uri('/auth/login'), headers: _jsonHeaders, body: body));
    return AuthSession.fromJson(data as Map<String, dynamic>);
  }

  /// Conta de quem tem o token (GET /auth/eu). Serve para confirmar, ao abrir
  /// a app, que a sessão guardada ainda vale.
  Future<User> fetchCurrentUser() async {
    final data =
        await _send(() => _client.get(_uri('/auth/eu'), headers: _headers));
    return User.fromJson(data as Map<String, dynamic>);
  }

  /// Cria a conta. O curso vem como "Eng. Informática · IADE" e é separado
  /// em uti_curso e uti_instituicao.
  Future<AuthSession> register({
    required String name,
    required String email,
    required String password,
    required String course,
  }) async {
    final parts = course.split(' · ');
    final body = jsonEncode({
      'nome': name,
      'email': email,
      'password': password,
      'curso': parts.first,
      'instituicao': parts.length > 1 ? parts.last : null,
    });
    final data = await _send(() =>
        _client.post(_uri('/auth/registo'), headers: _jsonHeaders, body: body));
    return AuthSession.fromJson(data as Map<String, dynamic>);
  }

  /// Junta um ficheiro à nota (POST /notas/:id/ficheiros). [type] é 'foto',
  /// 'video' ou 'audio'. Vai o caminho de uma imagem da app ou o conteúdo do
  /// ficheiro em base64.
  Future<Entry> addEntryFile(
    String entryId, {
    String type = 'foto',
    String? assetPath,
    List<int>? bytes,
    String? extension,
  }) async {
    final body = jsonEncode(
      bytes == null
          ? {'tipo': type, 'caminho': assetPath}
          : {
              'tipo': type,
              'extensao': extension,
              'conteudo': base64Encode(bytes)
            },
    );
    final data = await _send(
      () => _client.post(_uri('/notas/$entryId/ficheiros'),
          headers: _jsonHeaders, body: body),
    );
    return Entry.fromJson(data as Map<String, dynamic>);
  }

  /// Muda a foto de perfil de quem tem a sessão e devolve a conta atualizada.
  Future<User> changeProfilePhoto(Uint8List bytes, String extension) async {
    final body =
        jsonEncode({'extensao': extension, 'conteudo': base64Encode(bytes)});
    final data = await _send(() =>
        _client.put(_uri('/auth/eu/foto'), headers: _jsonHeaders, body: body));
    return User.fromJson(data as Map<String, dynamic>);
  }

  /// Muda o nome, o curso e a instituição de quem tem a sessão (PUT /auth/eu).
  Future<User> updateProfile(
      {required String name,
      required String course,
      required String institution}) async {
    final body =
        jsonEncode({'nome': name, 'curso': course, 'instituicao': institution});
    final data = await _send(
        () => _client.put(_uri('/auth/eu'), headers: _jsonHeaders, body: body));
    return User.fromJson(data as Map<String, dynamic>);
  }

  /// Muda a palavra-passe com a sessão iniciada (PUT /auth/eu/password).
  Future<void> changePassword(
      {required String current, required String newPassword}) async {
    final body = jsonEncode({'atual': current, 'nova': newPassword});
    await _send(() => _client.put(_uri('/auth/eu/password'),
        headers: _jsonHeaders, body: body));
  }

  /// Tira a foto de perfil (a app volta a mostrar as iniciais).
  Future<User> removeProfilePhoto() async {
    final data = await _send(
        () => _client.delete(_uri('/auth/eu/foto'), headers: _headers));
    return User.fromJson(data as Map<String, dynamic>);
  }

  /// Apaga a conta de quem tem a sessão e todos os dados dela.
  Future<void> deleteAccount() async {
    await _send(() => _client.delete(_uri('/auth/eu'), headers: _headers));
  }

  /// Todas as contas, com o estado de bloqueio (só para administradores).
  Future<List<User>> fetchUsers() async {
    final data =
        await _send(() => _client.get(_uri('/utilizadores'), headers: _headers))
            as List<dynamic>;
    return data.map((json) {
      final map = json as Map<String, dynamic>;
      final user = User.fromJson(map);
      if (map['bloqueado'] == true) user.failedLoginAttempts = 3;
      return user;
    }).toList();
  }

  Future<void> unlockUser(int id) async {
    await _send(() => _client.patch(_uri('/utilizadores/$id/desbloquear'),
        headers: _headers));
  }

  Future<void> blockUser(int id) async {
    await _send(() =>
        _client.patch(_uri('/utilizadores/$id/bloquear'), headers: _headers));
  }

  // ---------- Administração e desafios ----------

  Future<AdminSummary> fetchAdminSummary() async {
    final data = await _send(
        () => _client.get(_uri('/admin/resumo'), headers: _headers));
    return AdminSummary.fromJson(data as Map<String, dynamic>);
  }

  /// Estatística do número de seguidores por estudante (só para administradores).
  Future<FollowerStats> fetchFollowerStats() async {
    final data = await _send(() =>
        _client.get(_uri('/admin/estatisticas/seguidores'), headers: _headers));
    return FollowerStats.fromJson(data as Map<String, dynamic>);
  }

  /// Publicações recentes de toda a app, para o administrador moderar.
  Future<List<Post>> fetchAdminPosts() async {
    final data = await _send(
            () => _client.get(_uri('/admin/publicacoes'), headers: _headers))
        as List<dynamic>;
    return data
        .map((json) => Post.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<List<Challenge>> fetchChallenges() async {
    final data =
        await _send(() => _client.get(_uri('/desafios'), headers: _headers))
            as List<dynamic>;
    return data
        .map((json) => Challenge.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<Challenge> createChallenge({
    required String title,
    required String description,
    required DateTime start,
    required DateTime end,
  }) async {
    String day(DateTime date) => date.toIso8601String().substring(0, 10);
    final body = jsonEncode({
      'titulo': title,
      'descricao': description,
      'inicio': day(start),
      'fim': day(end)
    });
    final data = await _send(() =>
        _client.post(_uri('/desafios'), headers: _jsonHeaders, body: body));
    return Challenge.fromJson(data as Map<String, dynamic>);
  }

  // ---------- Notas (registos) ----------

  Future<List<Entry>> fetchEntries() async {
    final data =
        await _send(() => _client.get(_uri('/notas'), headers: _headers))
            as List<dynamic>;
    return data
        .map((json) => Entry.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Uma nota com os comentários.
  Future<Entry> fetchEntry(String id) async {
    final data =
        await _send(() => _client.get(_uri('/notas/$id'), headers: _headers));
    return Entry.fromJson(data as Map<String, dynamic>);
  }

  Future<Entry> createEntry({
    required int projectId,
    required String title,
    required String text,
    required EntryVisibility visibility,
    required List<String> tags,
    String? location,
    double? latitude,
    double? longitude,
  }) async {
    final body = jsonEncode({
      'projetoId': projectId,
      'titulo': title,
      'texto': text,
      'visibilidade': visibility.apiValue,
      'tags': tags,
      'local': location,
      'latitude': latitude,
      'longitude': longitude,
    });
    final data = await _send(
        () => _client.post(_uri('/notas'), headers: _jsonHeaders, body: body));
    return Entry.fromJson(data as Map<String, dynamic>);
  }

  Future<Entry> updateEntry(
    String id, {
    required int? projectId,
    required String title,
    required String text,
    required EntryVisibility visibility,
    required List<String> tags,
    String? location,
    double? latitude,
    double? longitude,
  }) async {
    final body = jsonEncode({
      'projetoId': projectId,
      'titulo': title,
      'texto': text,
      'visibilidade': visibility.apiValue,
      'tags': tags,
      'local': location,
      'latitude': latitude,
      'longitude': longitude,
    });
    final data = await _send(() =>
        _client.put(_uri('/notas/$id'), headers: _jsonHeaders, body: body));
    return Entry.fromJson(data as Map<String, dynamic>);
  }

  /// Tira uma fotografia da nota (DELETE /notas/:id/fotos/:fotoId).
  Future<Entry> deleteEntryPhoto(String id, int photoId) async {
    final data = await _send(() =>
        _client.delete(_uri('/notas/$id/fotos/$photoId'), headers: _headers));
    return Entry.fromJson(data as Map<String, dynamic>);
  }

  /// Tira da nota a foto, o vídeo ou o áudio ([type] = 'foto', 'video' ou 'audio').
  Future<Entry> deleteEntryFile(String id, String type) async {
    final data = await _send(() =>
        _client.delete(_uri('/notas/$id/ficheiros/$type'), headers: _headers));
    return Entry.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteEntry(String id) async {
    await _send(() => _client.delete(_uri('/notas/$id'), headers: _headers));
  }

  // ---------- Projetos e disciplinas ----------

  Future<List<Project>> fetchProjects() async {
    final data =
        await _send(() => _client.get(_uri('/projetos'), headers: _headers))
            as List<dynamic>;
    return data
        .map((json) => Project.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<Project> createProject({
    required String name,
    required String description,
    required EntryVisibility visibility,
    int? disciplineId,
    String? coverImage,
  }) async {
    final body = jsonEncode({
      'nome': name,
      'descricao': description,
      'visibilidade': visibility.apiValue,
      'disciplinaId': disciplineId,
      'capa': coverImage,
    });
    final data = await _send(() =>
        _client.post(_uri('/projetos'), headers: _jsonHeaders, body: body));
    return Project.fromJson(data as Map<String, dynamic>);
  }

  /// Edita um projeto (PUT /projetos/:id). disciplineId null tira a disciplina.
  Future<Project> updateProject({
    required int projectId,
    required String name,
    required String description,
    required EntryVisibility visibility,
    int? disciplineId,
  }) async {
    final body = jsonEncode({
      'nome': name,
      'descricao': description,
      'visibilidade': visibility.apiValue,
      'disciplinaId': disciplineId,
    });
    final data = await _send(() => _client.put(_uri('/projetos/$projectId'),
        headers: _jsonHeaders, body: body));
    return Project.fromJson(data as Map<String, dynamic>);
  }

  /// Apaga um projeto com os registos, comentários e ficheiros (DELETE /projetos/:id).
  Future<void> deleteProject(int projectId) async {
    await _send(
        () => _client.delete(_uri('/projetos/$projectId'), headers: _headers));
  }

  /// Muda a capa de um projeto: uma imagem da app ou uma foto (em base64).
  Future<Project> changeProjectCover(int projectId, PhotoChoice cover) async {
    final bytes = cover.bytes;
    final body = jsonEncode(
      bytes == null
          ? {'caminho': cover.assetPath}
          : {'extensao': cover.extension, 'conteudo': base64Encode(bytes)},
    );
    final data = await _send(() => _client.put(
        _uri('/projetos/$projectId/capa'),
        headers: _jsonHeaders,
        body: body));
    return Project.fromJson(data as Map<String, dynamic>);
  }

  Future<List<Discipline>> fetchDisciplines() async {
    final data =
        await _send(() => _client.get(_uri('/disciplinas'), headers: _headers))
            as List<dynamic>;
    return data
        .map((json) => Discipline.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Cria uma disciplina (só o administrador).
  Future<Discipline> createDiscipline(
      {required String name, String? area}) async {
    final body = jsonEncode({'nome': name, 'area': area});
    final data = await _send(() =>
        _client.post(_uri('/disciplinas'), headers: _jsonHeaders, body: body));
    return Discipline.fromJson(data as Map<String, dynamic>);
  }

  /// Apaga uma disciplina que não está a ser usada (só o administrador).
  Future<void> deleteDiscipline(int id) async {
    await _send(
        () => _client.delete(_uri('/disciplinas/$id'), headers: _headers));
  }

  // ---------- Comunidade, comentários e favoritos ----------

  /// Feed da Comunidade (GET /comunidade). Sem sessão só vêm notas públicas.
  Future<List<Post>> fetchCommunity(CommunityFeed feed,
      {String search = ''}) async {
    final query = {
      'feed': switch (feed) {
        CommunityFeed.following => 'seguir',
        CommunityFeed.discover => 'descobrir',
        CommunityFeed.groups => 'grupos',
      },
      if (search.trim().isNotEmpty) 'q': search.trim(),
    };
    final uri =
        Uri.parse('$_baseUrl/comunidade').replace(queryParameters: query);
    final data =
        await _send(() => _client.get(uri, headers: _headers)) as List<dynamic>;
    return data
        .map((json) => Post.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Marca ou tira dos favoritos. Devolve (favoritos, se é favorito).
  Future<({int count, bool isFavorite})> setFavorite(
      String entryId, bool favorite) async {
    final uri = _uri('/notas/$entryId/favorito');
    final data = await _send(
      () => favorite
          ? _client.put(uri, headers: _headers)
          : _client.delete(uri, headers: _headers),
    ) as Map<String, dynamic>;
    return (
      count: data['favoritos'] as int? ?? 0,
      isFavorite: data['favorito'] == true
    );
  }

  /// Publica um comentário e devolve todos os comentários da nota.
  Future<List<Comment>> addComment(String entryId, String text) async {
    final body = jsonEncode({'texto': text});
    final data = await _send(
      () => _client.post(_uri('/notas/$entryId/comentarios'),
          headers: _jsonHeaders, body: body),
    ) as List<dynamic>;
    return data
        .map((json) => Comment.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Apaga um comentário e devolve os que ficam (quem o escreveu, o dono do
  /// registo ou um administrador).
  Future<List<Comment>> deleteComment(String entryId, int commentId) async {
    final data = await _send(
      () => _client.delete(_uri('/notas/$entryId/comentarios/$commentId'),
          headers: _headers),
    ) as List<dynamic>;
    return data
        .map((json) => Comment.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Desafio da semana (pode não haver nenhum).
  /// Muda o estado de um desafio ([status] = 'ativo' ou 'terminado'); só para administradores.
  Future<Challenge> changeChallengeStatus(int id, String status) async {
    final body = jsonEncode({'estado': status});
    final data = await _send(() => _client.patch(_uri('/desafios/$id/estado'),
        headers: _jsonHeaders, body: body));
    return Challenge.fromJson(data as Map<String, dynamic>);
  }

  Future<Challenge?> fetchCurrentChallenge() async {
    final data = await _send(
        () => _client.get(_uri('/desafios/atual'), headers: _headers));
    return data == null
        ? null
        : Challenge.fromJson(data as Map<String, dynamic>);
  }

  Future<void> joinChallenge(int id) async {
    await _send(() =>
        _client.post(_uri('/desafios/$id/participar'), headers: _headers));
  }

  // ---------- Grupos de estudo ----------

  Future<List<StudyGroup>> fetchGroups() async {
    final data =
        await _send(() => _client.get(_uri('/grupos'), headers: _headers))
            as List<dynamic>;
    return data
        .map((json) => StudyGroup.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Cria um grupo (POST /grupos); quem o cria fica como dono.
  Future<StudyGroup> createGroup(
      {required String name, required String description}) async {
    final body = jsonEncode({'nome': name, 'descricao': description});
    final data = await _send(
        () => _client.post(_uri('/grupos'), headers: _jsonHeaders, body: body));
    return StudyGroup.fromJson(data as Map<String, dynamic>);
  }

  /// O dono muda o nome e a descrição do grupo (PUT /grupos/:id).
  Future<StudyGroup> updateGroup(int groupId,
      {required String name, required String description}) async {
    final body = jsonEncode({'nome': name, 'descricao': description});
    final data = await _send(() => _client.put(_uri('/grupos/$groupId'),
        headers: _jsonHeaders, body: body));
    return StudyGroup.fromJson(data as Map<String, dynamic>);
  }

  /// O dono apaga o grupo, com a conversa e os membros (DELETE /grupos/:id).
  Future<void> deleteGroup(int groupId) async {
    await _send(
        () => _client.delete(_uri('/grupos/$groupId'), headers: _headers));
  }

  /// Apaga uma mensagem da conversa do grupo (quem a escreveu ou o dono).
  Future<void> deleteGroupMessage(int groupId, int messageId) async {
    await _send(() => _client.delete(
        _uri('/grupos/$groupId/mensagens/$messageId'),
        headers: _headers));
  }

  /// O dono junta uma pessoa ao grupo.
  Future<StudyGroup> addGroupMember(int groupId, int userId) async {
    final data = await _send(() => _client
        .post(_uri('/grupos/$groupId/membros/$userId'), headers: _headers));
    return StudyGroup.fromJson(data as Map<String, dynamic>);
  }

  /// O dono tira uma pessoa do grupo.
  Future<StudyGroup> removeGroupMember(int groupId, int userId) async {
    final data = await _send(() => _client
        .delete(_uri('/grupos/$groupId/membros/$userId'), headers: _headers));
    return StudyGroup.fromJson(data as Map<String, dynamic>);
  }

  Future<StudyGroup> joinGroup(int id) async {
    final data = await _send(
        () => _client.post(_uri('/grupos/$id/membros'), headers: _headers));
    return StudyGroup.fromJson(data as Map<String, dynamic>);
  }

  Future<StudyGroup> leaveGroup(int id) async {
    final data = await _send(
        () => _client.delete(_uri('/grupos/$id/membros'), headers: _headers));
    return StudyGroup.fromJson(data as Map<String, dynamic>);
  }

  Future<StudyGroup> setGroupReminder(int id, {required bool active}) async {
    final body = jsonEncode({'ativo': active});
    final data = await _send(
      () => _client.patch(_uri('/grupos/$id/lembrete'),
          headers: _jsonHeaders, body: body),
    );
    return StudyGroup.fromJson(data as Map<String, dynamic>);
  }

  // ---------- Mensagens e pessoas ----------

  Future<List<Message>> fetchMessages() async {
    final data =
        await _send(() => _client.get(_uri('/mensagens'), headers: _headers))
            as List<dynamic>;
    return data
        .map((json) => Message.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Conversa de um grupo (só para os membros).
  Future<List<GroupMessage>> fetchGroupMessages(int groupId) async {
    final data = await _send(() =>
            _client.get(_uri('/grupos/$groupId/mensagens'), headers: _headers))
        as List<dynamic>;
    return data
        .map((json) => GroupMessage.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Escreve na conversa do grupo e devolve a conversa já com a mensagem nova.
  Future<List<GroupMessage>> sendGroupMessage(int groupId, String text) async {
    final body = jsonEncode({'texto': text});
    final data = await _send(
      () => _client.post(_uri('/grupos/$groupId/mensagens'),
          headers: _jsonHeaders, body: body),
    ) as List<dynamic>;
    return data
        .map((json) => GroupMessage.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Envia e devolve todas as mensagens do utilizador, já com a nova.
  /// Apaga uma mensagem privada que enviei; devolve as conversas atualizadas.
  Future<List<Message>> deleteMessage(int messageId) async {
    final data = await _send(() =>
            _client.delete(_uri('/mensagens/$messageId'), headers: _headers))
        as List<dynamic>;
    return data
        .map((json) => Message.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<List<Message>> sendMessage(int receiverId, String text) async {
    final body = jsonEncode({'destinatarioId': receiverId, 'texto': text});
    final data = await _send(
      () => _client.post(_uri('/mensagens'), headers: _jsonHeaders, body: body),
    ) as List<dynamic>;
    return data
        .map((json) => Message.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<void> markMessagesRead(int contactId) async {
    await _send(() =>
        _client.patch(_uri('/mensagens/lidas/$contactId'), headers: _headers));
  }

  /// Todas as pessoas da app (sem os administradores), com os contadores.
  Future<List<User>> fetchPeople() async {
    final data =
        await _send(() => _client.get(_uri('/pessoas'), headers: _headers))
            as List<dynamic>;
    return data
        .map((json) => User.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Seguir ou deixar de seguir (PUT / DELETE /pessoas/:id/seguir).
  /// Devolve a pessoa com os contadores atualizados.
  Future<User> setFollowing(int userId, bool follow) async {
    final uri = _uri('/pessoas/$userId/seguir');
    final data = await _send(
      () => follow
          ? _client.put(uri, headers: _headers)
          : _client.delete(uri, headers: _headers),
    );
    return User.fromJson(data as Map<String, dynamic>);
  }

  /// Perfil de uma pessoa (GET /pessoas/:id), com os contadores e se a sigo.
  Future<User> fetchPerson(int userId) async {
    final data = await _send(
        () => _client.get(_uri('/pessoas/$userId'), headers: _headers));
    return User.fromJson(data as Map<String, dynamic>);
  }

  /// Contadores do perfil: registos, seguidores e a seguir.
  Future<({int entries, int followers, int following})> fetchProfileStats(
      int userId) async {
    final data = await _send(
            () => _client.get(_uri('/pessoas/$userId'), headers: _headers))
        as Map<String, dynamic>;
    return (
      entries: data['registos'] as int? ?? 0,
      followers: data['seguidores'] as int? ?? 0,
      following: data['aSeguir'] as int? ?? 0,
    );
  }

  // ---------- Recuperar a palavra-passe ----------

  /// Muda a palavra-passe de uma conta (também a desbloqueia).
  Future<void> resetPassword(
      {required String email, required String password}) async {
    final body = jsonEncode({'email': email.trim(), 'password': password});
    await _send(() => _client.post(_uri('/auth/recuperar'),
        headers: _jsonHeaders, body: body));
  }

  // ---------- Pedido genérico ----------

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  /// Faz o pedido e devolve o JSON da resposta (ou null quando vem vazia).
  /// Qualquer falha passa a [AppException], para os ecrãs a mostrarem.
  Future<dynamic> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw const AppException(
        'O servidor demorou demasiado a responder. Tenta outra vez.',
        title: 'Sem resposta',
      );
    } on http.ClientException {
      throw const AppException(
        'Não foi possível ligar ao servidor. Confirma que a API está a correr (npm run dev).',
        title: 'Servidor indisponível',
      );
    }

    final text = utf8.decode(response.bodyBytes);
    final dynamic data = text.isEmpty ? null : jsonDecode(text);

    // 401 com token: a sessão já não vale. Sem token (por exemplo, a
    // palavra-passe errada no Entrar) segue como um erro normal.
    if (response.statusCode == 401 && token != null) {
      token = null;
      onSessionExpired?.call();
      throw const AppException('A sessão terminou. Entra outra vez.',
          title: 'Sessão terminada');
    }

    if (response.statusCode >= 400) {
      final message =
          data is Map<String, dynamic> ? data['erro'] as String? : null;
      throw AppException(
          message ?? 'O servidor respondeu com o erro ${response.statusCode}.');
    }
    return data;
  }
}
