import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/comment.dart';
import '../models/discipline.dart';
import '../models/entry.dart';
import '../models/enums.dart';
import '../models/project.dart';
import '../utils/api_config.dart';
import '../utils/app_exception.dart';
import '../utils/app_images.dart';

/// Pedidos HTTP à API do MyDay. É o único sítio da app que fala com o
/// servidor: converte o JSON nos modelos da app e os erros em [AppException].
class MyDayApi {
  MyDayApi({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _client;
  final String _baseUrl;

  static const Map<String, String> _jsonHeaders = {'Content-Type': 'application/json; charset=utf-8'};

  // ---------- Notas (registos) ----------

  Future<List<Entry>> fetchEntries() async {
    final data = await _send(() => _client.get(_uri('/notas'))) as List<dynamic>;
    return data.map((json) => _entryFromJson(json as Map<String, dynamic>)).toList();
  }

  /// Uma nota com os comentários.
  Future<Entry> fetchEntry(String id) async {
    final data = await _send(() => _client.get(_uri('/notas/$id')));
    return _entryFromJson(data as Map<String, dynamic>);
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
    final data = await _send(() => _client.post(_uri('/notas'), headers: _jsonHeaders, body: body));
    return _entryFromJson(data as Map<String, dynamic>);
  }

  Future<Entry> updateEntry(
    String id, {
    required String title,
    required String text,
    required EntryVisibility visibility,
    String? location,
  }) async {
    final body = jsonEncode({
      'titulo': title,
      'texto': text,
      'visibilidade': visibility.apiValue,
      'local': location,
    });
    final data = await _send(() => _client.put(_uri('/notas/$id'), headers: _jsonHeaders, body: body));
    return _entryFromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteEntry(String id) async {
    await _send(() => _client.delete(_uri('/notas/$id')));
  }

  // ---------- Projetos e disciplinas ----------

  Future<List<Project>> fetchProjects() async {
    final data = await _send(() => _client.get(_uri('/projetos'))) as List<dynamic>;
    return data.map((json) => _projectFromJson(json as Map<String, dynamic>)).toList();
  }

  Future<Project> createProject({
    required String name,
    required String description,
    required EntryVisibility visibility,
    required int ownerId,
    int? disciplineId,
  }) async {
    final body = jsonEncode({
      'nome': name,
      'descricao': description,
      'visibilidade': visibility.apiValue,
      'donoId': ownerId,
      'disciplinaId': disciplineId,
    });
    final data = await _send(() => _client.post(_uri('/projetos'), headers: _jsonHeaders, body: body));
    return _projectFromJson(data as Map<String, dynamic>);
  }

  Future<List<Discipline>> fetchDisciplines() async {
    final data = await _send(() => _client.get(_uri('/disciplinas'))) as List<dynamic>;
    return data.map((json) {
      final map = json as Map<String, dynamic>;
      return Discipline(id: map['id'] as int, name: map['nome'] as String, area: map['area'] as String?);
    }).toList();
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

    if (response.statusCode >= 400) {
      final message = data is Map<String, dynamic> ? data['erro'] as String? : null;
      throw AppException(message ?? 'O servidor respondeu com o erro ${response.statusCode}.');
    }
    return data;
  }

  // ---------- Conversão do JSON ----------

  Entry _entryFromJson(Map<String, dynamic> json) {
    final subject = Subject.fromDiscipline(json['disciplina'] as String?);
    final comments = (json['comentarios'] as List<dynamic>? ?? const [])
        .map((comment) => _commentFromJson(comment as Map<String, dynamic>))
        .toList();

    return Entry(
      id: json['id'].toString(),
      projectId: json['projetoId'] as int?,
      title: json['titulo'] as String,
      text: json['texto'] as String? ?? '',
      subject: subject,
      project: json['projeto'] as String? ?? '',
      createdAt: DateTime.parse(json['data'] as String),
      visibility: EntryVisibility.fromApi(json['visibilidade'] as String?),
      location: json['local'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      imagePath: AppImages.forSubject(subject),
      tags: [for (final tag in json['tags'] as List<dynamic>? ?? const []) tag as String],
      comments: comments,
    );
  }

  Comment _commentFromJson(Map<String, dynamic> json) {
    final author = json['autor'] as String? ?? 'Utilizador';
    return Comment(
      authorName: author,
      authorAvatar: AppImages.avatarFor(author),
      text: json['texto'] as String,
      createdAt: DateTime.parse(json['data'] as String),
    );
  }

  Project _projectFromJson(Map<String, dynamic> json) {
    final disciplineName = json['disciplina'] as String?;
    final subject = Subject.fromDiscipline(disciplineName);
    return Project(
      id: json['id'] as int,
      name: json['nome'] as String,
      description: json['descricao'] as String? ?? '',
      visibility: EntryVisibility.fromApi(json['visibilidade'] as String?),
      subject: subject,
      disciplineName: disciplineName,
      coverImage: AppImages.forSubject(subject),
    );
  }
}
