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
  final List<Map<String, dynamic>> _desafios = [
    {
      'id': 1,
      'titulo': 'Dezembro produtivo',
      'descricao': 'Registar três notas por semana',
      'inicio': '2026-12-01',
      'fim': '2026-12-31',
      'criador': 'Rodrigo Rodrigues',
      'estado': 'ativo',
    },
  ];
  int _nextNota = 1;

  /// Contas da "base de dados". Os dois primeiros emails também existem nos
  /// dados de exemplo da app; o Diogo só existe aqui.
  final List<Map<String, dynamic>> utilizadores = [
    {'id': 3, 'nome': 'Rodrigo Rodrigues', 'email': 'rodrigo@iade.pt', 'password': 'myday2026', 'tentativas': 0, 'admin': false, 'curso': 'Eng. Informática', 'instituicao': 'IADE'},
    {'id': 2, 'nome': 'Admin MyDay', 'email': 'admin@iade.pt', 'password': 'admin2026', 'tentativas': 0, 'admin': true, 'curso': null, 'instituicao': null},
    {'id': 8, 'nome': 'Diogo Martins', 'email': 'diogomartins@myday.pt', 'password': 'myday123', 'tentativas': 0, 'admin': false, 'curso': 'Engenharia Informática', 'instituicao': 'IADE'},
  ];

  /// Cabeçalho Authorization do último pedido (para confirmar que o token vai).
  String? lastAuthorization;

  late final MyDayApi api = MyDayApi(client: MockClient(_handle), baseUrl: 'http://fake');

  Map<String, dynamic> _publico(Map<String, dynamic> u) => {
        for (final entry in u.entries)
          if (entry.key != 'password' && entry.key != 'tentativas') entry.key: entry.value,
      };

  /// Utilizador do token "Bearer token-<id>", ou null.
  Map<String, dynamic>? _sessao(http.Request request) {
    final header = request.headers['Authorization'];
    if (header == null || !header.startsWith('Bearer token-')) return null;
    final id = int.tryParse(header.substring('Bearer token-'.length));
    return utilizadores.where((u) => u['id'] == id).firstOrNull;
  }

  static String _formatDate(DateTime date) => date.toIso8601String().substring(0, 19).replaceFirst('T', ' ');

  Future<http.Response> _handle(http.Request request) async {
    if (offline) throw http.ClientException('offline');

    final path = request.url.path;
    final segments = request.url.pathSegments;
    final body = request.body.isEmpty ? null : jsonDecode(request.body) as Map<String, dynamic>;
    lastAuthorization = request.headers['Authorization'];
    final sessao = _sessao(request);

    // ---------- Contas: as mesmas regras da API (3 tentativas) ----------
    if (path == '/auth/login') {
      final email = (body!['email'] as String).toLowerCase();
      final u = utilizadores.where((x) => x['email'] == email).firstOrNull;
      if (u == null) return _json({'erro': 'Email ou palavra-passe incorretos.'}, 401);
      if ((u['tentativas'] as int) >= 3) return _json({'erro': 'A conta está bloqueada.'}, 423);
      if (u['password'] != body['password']) {
        u['tentativas'] = (u['tentativas'] as int) + 1;
        final faltam = 3 - (u['tentativas'] as int);
        if (faltam <= 0) return _json({'erro': 'A conta está bloqueada.'}, 423);
        return _json({'erro': 'Palavra-passe incorreta. Tens mais $faltam tentativas.'}, 401);
      }
      u['tentativas'] = 0;
      return _json({'token': 'token-${u['id']}', 'utilizador': _publico(u)});
    }
    if (path == '/auth/registo') {
      final email = (body!['email'] as String).toLowerCase();
      if (utilizadores.any((x) => x['email'] == email)) {
        return _json({'erro': 'Já existe uma conta com este email.'}, 409);
      }
      final u = {
        'id': 100 + utilizadores.length,
        'nome': body['nome'],
        'email': email,
        'password': body['password'],
        'tentativas': 0,
        'admin': false,
        'curso': body['curso'],
        'instituicao': body['instituicao'],
      };
      utilizadores.add(u);
      return _json({'token': 'token-${u['id']}', 'utilizador': _publico(u)}, 201);
    }
    if (path == '/admin/resumo') {
      if (sessao?['admin'] != true) return _json({'erro': 'Só um administrador pode fazer isto.'}, 403);
      return _json({'utilizadores': utilizadores.length, 'projetos': _projetos.length, 'notas': _notas.length});
    }
    if (path == '/desafios' && request.method == 'GET') return _json(_desafios);
    if (path == '/desafios' && request.method == 'POST') {
      if (sessao?['admin'] != true) return _json({'erro': 'Só um administrador pode fazer isto.'}, 403);
      final desafio = {
        'id': _desafios.length + 1,
        'titulo': body!['titulo'],
        'descricao': body['descricao'],
        'inicio': body['inicio'],
        'fim': body['fim'],
        'criador': sessao!['nome'],
        'estado': 'agendado',
      };
      _desafios.insert(0, desafio);
      return _json(desafio, 201);
    }
    if (segments.isNotEmpty && segments.first == 'utilizadores') {
      if (sessao == null) return _json({'erro': 'Tens de entrar na tua conta.'}, 401);
      if (sessao['admin'] != true) return _json({'erro': 'Só um administrador pode gerir contas.'}, 403);
      if (request.method == 'GET') {
        return _json([for (final u in utilizadores) {..._publico(u), 'bloqueado': (u['tentativas'] as int) >= 3}]);
      }
      final u = utilizadores.firstWhere((x) => x['id'] == int.parse(segments[1]));
      u['tentativas'] = 0;
      return http.Response('', 204);
    }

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
        'donoId': sessao?['id'],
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
