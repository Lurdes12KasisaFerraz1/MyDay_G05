import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myday_app/data/myday_api.dart';

/// Servidor falso, em memória, que responde como a API myday_api.
/// Assim os testes correm sem Node.js nem MySQL, mas o JSON passa pelo
/// mesmo código de conversão que a app usa.
class FakeServer {
  FakeServer({int streakDays = 12}) {
    final now = DateTime.now();
    for (var day = 0; day < streakDays; day++) {
      final date = DateTime(now.year, now.month, now.day, 10).subtract(Duration(days: day));
      _notas.add({
        'id': _nextNota++,
        'projetoId': 1,
        'titulo': day == 0 ? 'Derivadas: regra da cadeia' : 'Estudo do dia $day',
        'texto': 'Notas de estudo.',
        'latitude': null,
        'longitude': null,
        'local': 'IADE',
        'visibilidade': 'privado',
        'data': _formatDate(date),
        'projeto': 'Cálculo I',
        'disciplina': 'Matemática',
        'tags': ['derivadas'],
        'comentarios': <Map<String, dynamic>>[],
      });
    }
  }

  /// Quando é true, todos os pedidos falham como se a API estivesse em baixo.
  bool offline = false;

  final List<Map<String, dynamic>> _projetos = [
    {'id': 1, 'nome': 'Cálculo I', 'descricao': 'Derivadas e integrais.', 'visibilidade': 'publico', 'disciplina': 'Matemática'},
    {'id': 2, 'nome': 'Bases de Dados', 'descricao': 'SQL.', 'visibilidade': 'privado', 'disciplina': 'Bases de Dados'},
  ];
  final List<Map<String, dynamic>> _disciplinas = [
    {'id': 1, 'nome': 'Matemática', 'area': 'Ciências'},
    {'id': 2, 'nome': 'Bases de Dados', 'area': 'Informática'},
  ];
  final List<Map<String, dynamic>> _notas = [];
  int _nextNota = 1;

  MyDayApi get api => MyDayApi(client: MockClient(_handle), baseUrl: 'http://fake');

  static String _formatDate(DateTime date) => date.toIso8601String().substring(0, 19).replaceFirst('T', ' ');

  Future<http.Response> _handle(http.Request request) async {
    if (offline) throw http.ClientException('offline');

    final path = request.url.path;
    final segments = request.url.pathSegments;
    final body = request.body.isEmpty ? null : jsonDecode(request.body) as Map<String, dynamic>;

    if (path == '/projetos' && request.method == 'GET') return _json(_projetos);
    if (path == '/disciplinas') return _json(_disciplinas);
    if (path == '/projetos' && request.method == 'POST') {
      final nome = body!['nome'] as String;
      if (_projetos.any((p) => (p['nome'] as String).toLowerCase() == nome.toLowerCase())) {
        return _json({'erro': 'Já existe um projeto com esse nome.'}, 400);
      }
      final disciplina = _disciplinas.where((d) => d['id'] == body['disciplinaId']).firstOrNull;
      final projeto = {
        'id': _projetos.length + 1,
        'nome': nome,
        'descricao': body['descricao'],
        'visibilidade': body['visibilidade'],
        'disciplina': disciplina?['nome'],
      };
      _projetos.add(projeto);
      return _json(projeto, 201);
    }

    if (path == '/notas' && request.method == 'GET') return _json(_notas);
    if (path == '/notas' && request.method == 'POST') {
      final projeto = _projetos.firstWhere((p) => p['id'] == body!['projetoId']);
      final nota = {
        'id': _nextNota++,
        'projetoId': projeto['id'],
        'titulo': body!['titulo'],
        'texto': body['texto'],
        'latitude': body['latitude'],
        'longitude': body['longitude'],
        'local': body['local'],
        'visibilidade': body['visibilidade'],
        'data': _formatDate(DateTime.now()),
        'projeto': projeto['nome'],
        'disciplina': projeto['disciplina'],
        'tags': body['tags'],
        'comentarios': <Map<String, dynamic>>[],
      };
      _notas.insert(0, nota);
      return _json(nota, 201);
    }

    if (segments.length == 2 && segments.first == 'notas') {
      final id = int.parse(segments[1]);
      final index = _notas.indexWhere((n) => n['id'] == id);
      if (index == -1) return _json({'erro': 'Nota não encontrada.'}, 404);

      switch (request.method) {
        case 'GET':
          return _json(_notas[index]);
        case 'PUT':
          _notas[index] = {
            ..._notas[index],
            'titulo': body!['titulo'],
            'texto': body['texto'],
            'visibilidade': body['visibilidade'],
            'local': body['local'],
          };
          return _json(_notas[index]);
        case 'DELETE':
          _notas.removeAt(index);
          return http.Response('', 204);
      }
    }
    return _json({'erro': 'Rota não encontrada.'}, 404);
  }

  /// Junta um comentário a uma nota, como se outra pessoa o tivesse escrito.
  void addComment(int notaId, String autor, String texto) {
    final nota = _notas.firstWhere((n) => n['id'] == notaId);
    (nota['comentarios'] as List).add({
      'id': 1,
      'texto': texto,
      'data': _formatDate(DateTime.now()),
      'autor': autor,
      'autorFoto': null,
    });
  }

  http.Response _json(Object data, [int status = 200]) => http.Response.bytes(
        utf8.encode(jsonEncode(data)),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
}
