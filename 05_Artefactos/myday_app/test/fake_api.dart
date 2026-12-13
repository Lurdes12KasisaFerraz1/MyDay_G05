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
      final date = DateTime(now.year, now.month, now.day, 10)
          .subtract(Duration(days: day));
      _notas.add({
        'id': _nextNota++,
        'projetoId': 1,
        'titulo':
            day == 0 ? 'Derivadas: regra da cadeia' : 'Estudo do dia $day',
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

  /// Projetos do Rodrigo (id 3), o utilizador dos testes por omissão: o
  /// Diário só mostra os registos dos projetos de quem tem a sessão.
  final List<Map<String, dynamic>> _projetos = [
    {
      'id': 1,
      'donoId': 3,
      'nome': 'Cálculo I',
      'descricao': 'Derivadas e integrais.',
      'visibilidade': 'publico',
      'disciplina': 'Matemática'
    },
    {
      'id': 2,
      'donoId': 3,
      'nome': 'Bases de Dados',
      'descricao': 'SQL.',
      'visibilidade': 'privado',
      'disciplina': 'Bases de Dados'
    },
  ];
  final List<Map<String, dynamic>> _disciplinas = [
    {'id': 1, 'nome': 'Matemática', 'area': 'Ciências', 'projetos': 0},
    {'id': 2, 'nome': 'Bases de Dados', 'area': 'Informática', 'projetos': 1},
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
      'participantes': 4,
    },
  ];
  int _nextNota = 1;

  /// Contas da "base de dados". Os dois primeiros emails também existem nos
  /// dados de exemplo da app; o Diogo só existe aqui.
  final List<Map<String, dynamic>> utilizadores = [
    {
      'id': 3,
      'nome': 'Rodrigo Rodrigues',
      'email': 'rodrigo@iade.pt',
      'password': 'myday2026',
      'tentativas': 0,
      'admin': false,
      'curso': 'Eng. Informática',
      'instituicao': 'IADE'
    },
    {
      'id': 2,
      'nome': 'Admin MyDay',
      'email': 'admin@iade.pt',
      'password': 'admin2026',
      'tentativas': 0,
      'admin': true,
      'curso': null,
      'instituicao': null
    },
    {
      'id': 8,
      'nome': 'Diogo Martins',
      'email': 'diogomartins@myday.pt',
      'password': 'myday123',
      'tentativas': 0,
      'admin': false,
      'curso': 'Engenharia Informática',
      'instituicao': 'IADE',
      'foto': '/uploads/fotos/diogomartins.jpg'
    },
    {
      'id': 1,
      'nome': 'Carla Sebastião',
      'email': 'carlasebastiao@myday.pt',
      'password': 'myday123',
      'tentativas': 0,
      'admin': false,
      'curso': 'Engenharia Informática',
      'instituicao': 'IADE'
    },
    {
      'id': 9,
      'nome': 'Inês Fonseca',
      'email': 'inesfonseca@myday.pt',
      'password': 'myday123',
      'tentativas': 0,
      'admin': false,
      'curso': 'Química',
      'instituicao': 'FCUL',
      'foto': '/uploads/fotos/inesfonseca.jpg'
    },
    {
      'id': 14,
      'nome': 'Tiago Moreira',
      'email': 'tiagomoreira@myday.pt',
      'password': 'myday123',
      'tentativas': 0,
      'admin': false,
      'curso': 'Química',
      'instituicao': 'FCUL',
      'foto': '/uploads/fotos/tiagomoreira.jpg'
    },
  ];

  Map<String, dynamic> _pessoa(int id) => {
        for (final entry
            in utilizadores.firstWhere((u) => u['id'] == id).entries)
          if (['id', 'nome', 'foto', 'curso', 'instituicao']
              .contains(entry.key))
            entry.key: entry.value,
      };

  // ---------- Comunidade: publicações de outras pessoas ----------
  late final List<Map<String, dynamic>> _publicacoes = [
    {
      'id': 100,
      'projetoId': 10,
      'titulo': 'Titulação ácido-base',
      'texto': 'Registei a mudança de cor no ponto de equivalência.',
      'visibilidade': 'publico',
      'data': _formatDate(DateTime.now().subtract(const Duration(hours: 2))),
      'projeto': 'Titulações',
      'disciplina': 'Química Analítica',
      'tags': ['titulação'],
      'autor': _pessoa(9),
      'favoritos': 2,
      'numComentarios': 4,
      'favorito': false,
    },
    {
      'id': 101,
      'projetoId': 11,
      'titulo': 'Só para amigos',
      'texto': 'Não aparece ao convidado.',
      'visibilidade': 'amigos',
      'data': _formatDate(DateTime.now().subtract(const Duration(days: 1))),
      'projeto': 'Laboratório',
      'disciplina': 'Química Analítica',
      'tags': <String>[],
      'autor': _pessoa(14),
      'favoritos': 0,
      'numComentarios': 0,
      'favorito': false,
    },
  ];

  /// Quem segue quem (ids). O Diogo e o Rodrigo seguem a Inês; o Tiago
  /// segue o Diogo, que ainda não o segue (aparece em "Seguem-te").
  final Map<int, Set<int>> sigo = {
    8: {9},
    3: {9},
    14: {8},
  };

  /// Quem favoritou cada nota.
  final Map<int, Set<int>> _favoritos = {};

  /// Inscrições nos desafios.
  final Set<(int, int)> participacoes = {};

  // ---------- Grupos ----------
  late final List<Map<String, dynamic>> _grupos = [
    {
      'id': 2,
      'nome': 'Estudo de Bases de Dados',
      'descricao': 'Sessões de estudo para o teste de BD',
      'dataCriacao': '2026-10-18 18:00:00',
      'projetosPartilhados': 3,
      'membros': [
        {..._pessoa(1), 'papel': 'dono', 'dataEntrada': '2026-10-20 12:00:00'},
        {
          ..._pessoa(8),
          'papel': 'membro',
          'dataEntrada': '2026-10-21 18:00:00'
        },
        {
          ..._pessoa(3),
          'papel': 'membro',
          'dataEntrada': '2026-10-21 18:00:00'
        },
      ],
      'lembrete': {
        'titulo': 'Sessão de estudo de BD',
        'horario': 'Dias úteis · 18:30',
        'ativo': true
      },
    },
    {
      'id': 1,
      'nome': 'Laboratório de Química Orgânica',
      'descricao': 'Preparação das aulas práticas de laboratório',
      'dataCriacao': '2026-10-15 12:00:00',
      'projetosPartilhados': 2,
      'membros': [
        {..._pessoa(14), 'papel': 'dono', 'dataEntrada': '2026-10-17 12:00:00'},
        {
          ..._pessoa(9),
          'papel': 'membro',
          'dataEntrada': '2026-10-18 18:00:00'
        },
      ],
      'lembrete': null,
    },
  ];

  // ---------- Mensagens ----------
  final List<Map<String, dynamic>> _mensagens = [
    {
      'id': 1,
      'de': 1,
      'para': 8,
      'texto': 'Partilhei contigo o projeto.',
      'envio': DateTime(2026, 12, 5, 19),
      'leitura': DateTime(2026, 12, 5, 20)
    },
    {
      'id': 2,
      'de': 8,
      'para': 1,
      'texto': 'Obrigado!',
      'envio': DateTime(2026, 12, 5, 20, 5),
      'leitura': DateTime(2026, 12, 5, 21)
    },
    {
      'id': 3,
      'de': 14,
      'para': 8,
      'texto': 'Tens a resolução do exercício 5?',
      'envio': DateTime(2026, 12, 6, 18),
      'leitura': null
    },
    {
      'id': 4,
      'de': 9,
      'para': 3,
      'texto': 'Gostei do teu registo!',
      'envio': DateTime(2026, 12, 6, 9),
      'leitura': null
    },
  ];

  /// Número para os ficheiros e fotos novos (como o fic_id da base de dados).
  int _proximoFicheiro = 1;

  // ---------- Conversa dos grupos (id do grupo → mensagens) ----------
  final Map<int, List<Map<String, dynamic>>> _mensagensGrupo = {};

  /// Simula uma mensagem enviada por outra pessoa (noutro telemóvel).
  void receiveMessage(
      {required int from, required int to, required String text}) {
    _mensagens.add({
      'id': _mensagens.length + 1,
      'de': from,
      'para': to,
      'texto': text,
      'envio': DateTime.now(),
      'leitura': null,
    });
  }

  List<Map<String, dynamic>> _mensagensDe(int id) => [
        for (final m in _mensagens)
          if (m['de'] == id || m['para'] == id)
            {
              'id': m['id'],
              'remetenteId': m['de'],
              'destinatarioId': m['para'],
              'texto': m['texto'],
              'dataEnvio': _formatDate(m['envio'] as DateTime),
              'dataLeitura': m['leitura'] == null
                  ? null
                  : _formatDate(m['leitura'] as DateTime),
              'contacto':
                  _pessoa(m['de'] == id ? m['para'] as int : m['de'] as int),
            },
      ];

  /// Cabeçalho Authorization do último pedido (para confirmar que o token vai).
  String? lastAuthorization;

  late final MyDayApi api =
      MyDayApi(client: MockClient(_handle), baseUrl: 'http://fake');

  /// Outra ligação ao mesmo servidor, como se fosse outro telemóvel (com outra sessão).
  MyDayApi newApi() =>
      MyDayApi(client: MockClient(_handle), baseUrl: 'http://fake');

  Map<String, dynamic> _publico(Map<String, dynamic> u) => {
        for (final entry in u.entries)
          if (entry.key != 'password' && entry.key != 'tentativas')
            entry.key: entry.value,
      };

  /// Utilizador do token `Bearer token-<id>`, ou null.
  Map<String, dynamic>? _sessao(http.Request request) {
    final header = request.headers['Authorization'];
    if (header == null || !header.startsWith('Bearer token-')) return null;
    final id = int.tryParse(header.substring('Bearer token-'.length));
    return utilizadores.where((u) => u['id'] == id).firstOrNull;
  }

  static String _formatDate(DateTime date) =>
      date.toIso8601String().substring(0, 19).replaceFirst('T', ' ');

  Future<http.Response> _handle(http.Request request) async {
    if (offline) throw http.ClientException('offline');

    final path = request.url.path;
    final segments = request.url.pathSegments;
    final body = request.body.isEmpty
        ? null
        : jsonDecode(request.body) as Map<String, dynamic>;
    lastAuthorization = request.headers['Authorization'];
    final sessao = _sessao(request);

    // ---------- Contas: as mesmas regras da API (3 tentativas) ----------
    if (path == '/auth/login') {
      final email = (body!['email'] as String).toLowerCase();
      final u = utilizadores.where((x) => x['email'] == email).firstOrNull;
      if (u == null) {
        return _json({'erro': 'Email ou palavra-passe incorretos.'}, 401);
      }
      if ((u['tentativas'] as int) >= 3) {
        return _json({'erro': 'A conta está bloqueada.'}, 423);
      }
      if (u['password'] != body['password']) {
        u['tentativas'] = (u['tentativas'] as int) + 1;
        final faltam = 3 - (u['tentativas'] as int);
        if (faltam <= 0) return _json({'erro': 'A conta está bloqueada.'}, 423);
        return _json(
            {'erro': 'Palavra-passe incorreta. Tens mais $faltam tentativas.'},
            401);
      }
      u['tentativas'] = 0;
      return _json({'token': 'token-${u['id']}', 'utilizador': _publico(u)});
    }
    if (path == '/auth/eu' && request.method == 'PUT') {
      if (sessao == null) {
        return _json({'erro': 'Tens de entrar na tua conta.'}, 401);
      }
      final nome =
          (body!['nome'] as String? ?? sessao['nome'] as String).trim();
      if (nome.isEmpty) return _json({'erro': 'O nome é obrigatório.'}, 400);
      String? textoOuNulo(Object? valor) =>
          (valor as String?)?.trim().isEmpty ?? true
              ? null
              : (valor as String).trim();
      sessao
        ..['nome'] = nome
        ..['curso'] = body.containsKey('curso')
            ? textoOuNulo(body['curso'])
            : sessao['curso']
        ..['instituicao'] = body.containsKey('instituicao')
            ? textoOuNulo(body['instituicao'])
            : sessao['instituicao'];
      return _json(_publico(sessao));
    }
    if (path == '/auth/eu/password') {
      if (sessao == null) {
        return _json({'erro': 'Tens de entrar na tua conta.'}, 401);
      }
      if (body!['atual'] != sessao['password']) {
        return _json({'erro': 'A palavra-passe atual está errada.'}, 400);
      }
      sessao['password'] = body['nova'];
      return http.Response('', 204);
    }
    if (path == '/auth/eu' && request.method == 'GET') {
      if (sessao == null) {
        return _json({'erro': 'A sessão terminou. Entra outra vez.'}, 401);
      }
      return _json(_publico(sessao));
    }
    if (path == '/auth/eu' && request.method == 'DELETE') {
      if (sessao == null) return _json({'erro': 'Sessão em falta.'}, 401);
      if (sessao['admin'] == true) {
        return _json(
            {'erro': 'Uma conta de administrador não pode ser apagada na app.'},
            403);
      }
      utilizadores.removeWhere((x) => x['id'] == sessao['id']);
      return http.Response('', 204);
    }
    if (path == '/auth/eu/foto') {
      if (sessao == null) {
        return _json({'erro': 'Tens de entrar na tua conta.'}, 401);
      }
      final u = utilizadores.firstWhere((x) => x['id'] == sessao['id']);
      u['foto'] = request.method == 'PUT'
          ? '/uploads/perfis/${u['id']}/foto.${body!['extensao']}'
          : null;
      return _json(_publico(u));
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
      return _json(
          {'token': 'token-${u['id']}', 'utilizador': _publico(u)}, 201);
    }
    if (path == '/admin/resumo') {
      if (sessao?['admin'] != true) {
        return _json({'erro': 'Só um administrador pode fazer isto.'}, 403);
      }
      return _json({
        'utilizadores': utilizadores.length,
        'projetos': _projetos.length,
        'notas': _notas.length,
        'bloqueadas':
            utilizadores.where((u) => (u['tentativas'] as int) >= 3).length,
        'desafiosAtivos': 1,
      });
    }
    if (path == '/admin/estatisticas/seguidores') {
      if (sessao?['admin'] != true) {
        return _json({'erro': 'Só um administrador pode fazer isto.'}, 403);
      }
      // A mesma resposta que a API real dá com os dados oficiais (02_inserts.sql).
      return _json({
        'total': 13,
        'tabela': [
          {'valor': 0, 'absoluta': 3, 'relativa': 3 / 13, 'acumulada': 3},
          {'valor': 1, 'absoluta': 6, 'relativa': 6 / 13, 'acumulada': 9},
          {'valor': 2, 'absoluta': 1, 'relativa': 1 / 13, 'acumulada': 10},
          {'valor': 3, 'absoluta': 1, 'relativa': 1 / 13, 'acumulada': 11},
          {'valor': 5, 'absoluta': 1, 'relativa': 1 / 13, 'acumulada': 12},
          {'valor': 6, 'absoluta': 1, 'relativa': 1 / 13, 'acumulada': 13},
        ],
        'media': 22 / 13,
        'mediana': 1,
        'moda': 1,
        'variancia': 3.2899408284023672,
        'desvioPadrao': 1.8138194034694763,
        'quartis': [1, 1, 2],
        'limiteAtipicos': 3.5,
        'atipicos': [
          {'nome': 'Lurdes Ferraz', 'seguidores': 6},
          {'nome': 'Catarina Lopes', 'seguidores': 5},
        ],
      });
    }
    if (path == '/admin/publicacoes') {
      if (sessao?['admin'] != true) {
        return _json({'erro': 'Só um administrador pode fazer isto.'}, 403);
      }
      return _json(_publicacoes);
    }
    if (path == '/desafios' && request.method == 'GET') return _json(_desafios);
    if (path == '/desafios' && request.method == 'POST') {
      if (sessao?['admin'] != true) {
        return _json({'erro': 'Só um administrador pode fazer isto.'}, 403);
      }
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
      if (sessao == null) {
        return _json({'erro': 'Tens de entrar na tua conta.'}, 401);
      }
      if (sessao['admin'] != true) {
        return _json({'erro': 'Só um administrador pode gerir contas.'}, 403);
      }
      if (request.method == 'GET') {
        return _json([
          for (final u in utilizadores)
            {..._publico(u), 'bloqueado': (u['tentativas'] as int) >= 3}
        ]);
      }
      final u =
          utilizadores.firstWhere((x) => x['id'] == int.parse(segments[1]));
      if (segments[2] == 'bloquear') {
        if (u['admin'] == true) {
          return _json(
              {'erro': 'Não é possível bloquear um administrador.'}, 400);
        }
        u['tentativas'] = 3;
      } else {
        u['tentativas'] = 0;
      }
      return http.Response('', 204);
    }

    // ---------- Recuperar a palavra-passe ----------
    if (path == '/auth/recuperar') {
      final email = (body!['email'] as String).toLowerCase();
      final u = utilizadores.where((x) => x['email'] == email).firstOrNull;
      if (u == null) {
        return _json({'erro': 'Não existe nenhuma conta com este email.'}, 404);
      }
      u['password'] = body['password'];
      u['tentativas'] = 0;
      return http.Response('', 204);
    }

    // ---------- Comunidade e desafio da semana ----------
    if (path == '/comunidade') {
      final feed = request.url.queryParameters['feed'];
      final q = (request.url.queryParameters['q'] ?? '').toLowerCase();
      final me = sessao?['id'] as int?;
      final lista = _publicacoes.where((p) {
        final autor = (p['autor'] as Map)['id'] as int;
        if (me == null) return p['visibilidade'] == 'publico';
        final segue = sigo[me]?.contains(autor) ?? false;
        // Como a API: o Descobrir mostra todas as públicas, de quem sigo ou não.
        if (feed == 'descobrir') return p['visibilidade'] == 'publico';
        if (feed == 'grupos') return false;
        return segue;
      }).where((p) =>
          q.isEmpty || (p['titulo'] as String).toLowerCase().contains(q));
      return _json([
        for (final p in lista)
          {
            ...p,
            'favorito':
                me != null && (_favoritos[p['id']]?.contains(me) ?? false)
          }
      ]);
    }
    if (path == '/desafios/atual') {
      return _json({
        'id': 3,
        'titulo': 'Explica um conceito em 60 segundos de vídeo',
        'descricao': 'Grava um vídeo curto.',
        'inicio': '2026-11-30',
        'fim': '2026-12-06',
        'criador': 'Lurdes Ferraz',
        'estado': 'ativo',
        'participo':
            sessao != null && participacoes.contains((sessao['id'] as int, 3)),
      });
    }
    if (segments.length == 3 &&
        segments.first == 'desafios' &&
        segments[2] == 'estado') {
      // Como a API: só o administrador muda o estado (ativo ou terminado).
      if (sessao?['admin'] != true) {
        return _json({'erro': 'Só um administrador pode fazer isto.'}, 403);
      }
      final estado = body!['estado'];
      if (estado != 'ativo' && estado != 'terminado') {
        return _json({'erro': 'O estado tem de ser: ativo ou terminado.'}, 400);
      }
      final desafio =
          _desafios.firstWhere((d) => d['id'] == int.parse(segments[1]));
      desafio['estado'] = estado;
      return _json(desafio);
    }
    if (segments.length == 3 &&
        segments.first == 'desafios' &&
        segments[2] == 'participar') {
      if (sessao == null) {
        return _json({'erro': 'Tens de entrar na tua conta.'}, 401);
      }
      participacoes.add((sessao['id'] as int, int.parse(segments[1])));
      return http.Response('', 204);
    }

    // Apagar um comentário (DELETE /notas/:id/comentarios/:comentarioId): quem o
    // escreveu ou o dono do projeto da nota, como na API.
    if (segments.length == 4 &&
        segments.first == 'notas' &&
        segments[2] == 'comentarios') {
      if (sessao == null) {
        return _json({'erro': 'Tens de entrar na tua conta.'}, 401);
      }
      final nota = [..._notas, ..._publicacoes]
          .where((n) => n['id'] == int.parse(segments[1]))
          .firstOrNull;
      if (nota == null) return _json({'erro': 'Nota não encontrada.'}, 404);
      final comentarios = nota.putIfAbsent(
          'comentarios', () => <Map<String, dynamic>>[]) as List;
      final comentario = comentarios
          .where((c) => c['id'] == int.parse(segments[3]))
          .firstOrNull;
      if (comentario == null) {
        return _json({'erro': 'Comentário não encontrado.'}, 404);
      }
      final projeto =
          _projetos.where((p) => p['id'] == nota['projetoId']).firstOrNull;
      final podeApagar = (comentario['autor'] as Map)['id'] == sessao['id'] ||
          projeto?['donoId'] == sessao['id'] ||
          sessao['admin'] == true;
      if (!podeApagar) {
        return _json({
          'erro':
              'Só quem escreveu o comentário ou o dono do registo o pode apagar.'
        }, 403);
      }
      comentarios.remove(comentario);
      return _json(comentarios);
    }

    // Tirar uma foto (DELETE /notas/:id/fotos/:fotoId) ou o vídeo ou áudio
    // (DELETE /notas/:id/ficheiros/:tipo) de uma nota.
    if (segments.length == 4 &&
        segments.first == 'notas' &&
        request.method == 'DELETE') {
      final nota = _notas.firstWhere((n) => n['id'] == int.parse(segments[1]));
      if (segments[2] == 'fotos') {
        final fotoId = int.parse(segments[3]);
        nota['fotos'] = [
          for (final foto in nota['fotos'] as List<dynamic>? ?? const [])
            if ((foto as Map)['id'] != fotoId) foto,
        ];
      } else {
        nota.remove(segments[3]);
      }
      return _json(nota);
    }

    // ---------- Favoritos e comentários ----------
    if (segments.length == 3 && segments.first == 'notas') {
      if (sessao == null) {
        return _json({'erro': 'Tens de entrar na tua conta.'}, 401);
      }
      final id = int.parse(segments[1]);
      final nota =
          [..._notas, ..._publicacoes].where((n) => n['id'] == id).firstOrNull;
      if (nota == null) return _json({'erro': 'Nota não encontrada.'}, 404);
      final me = sessao['id'] as int;
      if (segments[2] == 'ficheiros') {
        // Como a API: guarda o caminho da imagem da app ou um ficheiro em uploads/notas/<id>/.
        final tipo = body!['tipo'] as String;
        final caminho = body['caminho'] ??
            '/uploads/notas/$id/$tipo${_proximoFicheiro++}.${body['extensao']}';
        if (tipo == 'foto') {
          // As fotos juntam-se (até 5); o vídeo e o áudio substituem os anteriores.
          final fotos = [...(nota['fotos'] as List<dynamic>? ?? const [])];
          if (fotos.length >= 5) {
            return _json(
                {'erro': 'Cada registo tem no máximo 5 fotografias.'}, 400);
          }
          fotos.add({'id': _proximoFicheiro++, 'caminho': caminho});
          nota['fotos'] = fotos;
        } else {
          nota[tipo] = caminho;
        }
        return _json(nota, 201);
      }
      if (segments[2] == 'favorito') {
        final quem = _favoritos.putIfAbsent(id, () => <int>{});
        if (request.method == 'PUT') {
          quem.add(me);
        } else {
          quem.remove(me);
        }
        return _json(
            {...nota, 'favoritos': quem.length, 'favorito': quem.contains(me)});
      }
      if (segments[2] == 'comentarios') {
        final comentarios = nota.putIfAbsent(
            'comentarios', () => <Map<String, dynamic>>[]) as List;
        comentarios.add({
          'id': _proximoFicheiro++,
          'texto': body!['texto'],
          'data': _formatDate(DateTime.now()),
          'autor': _pessoa(me),
        });
        return _json(comentarios, 201);
      }
    }

    // ---------- Grupos ----------
    if (segments.isNotEmpty && segments.first == 'grupos') {
      if (sessao == null) {
        return _json({'erro': 'Tens de entrar na tua conta.'}, 401);
      }
      final me = sessao['id'] as int;
      if (segments.length == 1 && request.method == 'POST') {
        // Criar um grupo: quem o cria fica como dono.
        final grupo = <String, dynamic>{
          'id': _grupos.length + 100,
          'nome': body!['nome'],
          'descricao': body['descricao'],
          'dataCriacao': _formatDate(DateTime.now()),
          'projetosPartilhados': 0,
          'membros': [
            {
              ..._pessoa(me),
              'papel': 'dono',
              'dataEntrada': _formatDate(DateTime.now())
            },
          ],
          'lembrete': null,
        };
        _grupos.insert(0, grupo);
        return _json(grupo, 201);
      }
      if (segments.length == 1) return _json(_grupos);
      final grupo =
          _grupos.where((g) => g['id'] == int.parse(segments[1])).firstOrNull;
      if (grupo == null) return _json({'erro': 'Grupo não encontrado.'}, 404);
      final membros = grupo['membros'] as List;
      final souDono = membros.any((m) => m['id'] == me && m['papel'] == 'dono');
      // Como a API: só o dono edita ou apaga o grupo e liga o lembrete.
      if (segments.length == 2) {
        if (!souDono) {
          return _json({'erro': 'Só o dono pode alterar o grupo.'}, 403);
        }
        if (request.method == 'DELETE') {
          _grupos.remove(grupo);
          _mensagensGrupo.remove(grupo['id']);
          return http.Response('', 204);
        }
        grupo['nome'] = body!['nome'] ?? grupo['nome'];
        grupo['descricao'] = body['descricao'] ?? grupo['descricao'];
        return _json(grupo);
      }
      if (segments[2] == 'lembrete' && !souDono) {
        return _json(
            {'erro': 'Só o dono liga e desliga o lembrete do grupo.'}, 403);
      }
      if (segments.length == 4 &&
          segments[2] == 'mensagens' &&
          request.method == 'DELETE') {
        final conversa = _mensagensGrupo[grupo['id']] ?? [];
        final id = int.parse(segments[3]);
        final mensagem = conversa.where((m) => m['id'] == id).firstOrNull;
        if (mensagem == null) {
          return _json({'erro': 'Mensagem não encontrada.'}, 404);
        }
        if ((mensagem['autor'] as Map)['id'] != me && !souDono) {
          return _json({
            'erro':
                'Só quem escreveu a mensagem ou o dono do grupo a pode apagar.'
          }, 403);
        }
        conversa.remove(mensagem);
        return http.Response('', 204);
      }
      if (segments.length == 4 && segments[2] == 'membros') {
        // Como a API: só o dono junta ou tira outras pessoas.
        final dono = membros.any((m) => m['id'] == me && m['papel'] == 'dono');
        if (!dono) {
          return _json(
              {'erro': 'Só o dono do grupo pode mudar os membros.'}, 403);
        }
        final pessoaId = int.parse(segments[3]);
        if (request.method == 'POST') {
          if (membros.any((m) => m['id'] == pessoaId)) {
            return _json({'erro': 'Essa pessoa já está no grupo.'}, 409);
          }
          membros.add({
            ..._pessoa(pessoaId),
            'papel': 'membro',
            'dataEntrada': _formatDate(DateTime.now())
          });
          return _json(grupo, 201);
        }
        membros.removeWhere((m) => m['id'] == pessoaId && m['papel'] != 'dono');
        return _json(grupo);
      }
      if (segments[2] == 'mensagens') {
        // Como a API: só os membros leem e escrevem na conversa do grupo.
        if (!membros.any((m) => m['id'] == me)) {
          return _json(
              {'erro': 'Só os membros do grupo veem a conversa.'}, 403);
        }
        final conversa =
            _mensagensGrupo.putIfAbsent(grupo['id'] as int, () => []);
        if (request.method == 'POST') {
          conversa.add({
            'id': conversa.length + 1,
            'texto': body!['texto'],
            'dataEnvio': _formatDate(DateTime.now()),
            'autor': _pessoa(me),
          });
          return _json(conversa, 201);
        }
        return _json(conversa);
      }
      if (segments[2] == 'membros' && request.method == 'POST') {
        membros.add({
          ..._pessoa(me),
          'papel': 'membro',
          'dataEntrada': _formatDate(DateTime.now())
        });
      } else if (segments[2] == 'membros' && request.method == 'DELETE') {
        final papel = membros.firstWhere((m) => m['id'] == me)['papel'];
        if (papel == 'dono') {
          return _json({'erro': 'O dono não pode sair do grupo.'}, 400);
        }
        membros.removeWhere((m) => m['id'] == me);
      } else if (segments[2] == 'lembrete') {
        (grupo['lembrete'] as Map)['ativo'] = body!['ativo'];
      }
      return _json(grupo);
    }

    // ---------- Mensagens e pessoas ----------
    if (segments.isNotEmpty && segments.first == 'mensagens') {
      if (sessao == null) {
        return _json({'erro': 'Tens de entrar na tua conta.'}, 401);
      }
      final me = sessao['id'] as int;
      if (request.method == 'GET') return _json(_mensagensDe(me));
      if (request.method == 'DELETE') {
        // Como a API: só quem enviou a mensagem a apaga.
        final mensagem = _mensagens
            .where((m) => m['id'] == int.parse(segments[1]))
            .firstOrNull;
        if (mensagem == null) {
          return _json({'erro': 'Mensagem não encontrada.'}, 404);
        }
        if (mensagem['de'] != me) {
          return _json(
              {'erro': 'Só podes apagar as mensagens que enviaste.'}, 403);
        }
        _mensagens.remove(mensagem);
        return _json(_mensagensDe(me));
      }
      if (request.method == 'POST') {
        _mensagens.add({
          'id': _mensagens.fold<int>(
                  0,
                  (maior, m) =>
                      (m['id'] as int) > maior ? m['id'] as int : maior) +
              1,
          'de': me,
          'para': body!['destinatarioId'],
          'texto': body['texto'],
          'envio': DateTime.now(),
          'leitura': null,
        });
        return _json(_mensagensDe(me), 201);
      }
      final contacto = int.parse(segments[2]);
      for (final m in _mensagens) {
        if (m['de'] == contacto && m['para'] == me) {
          m['leitura'] ??= DateTime.now();
        }
      }
      return http.Response('', 204);
    }
    if (segments.isNotEmpty && segments.first == 'pessoas') {
      if (sessao == null) {
        return _json({'erro': 'Tens de entrar na tua conta.'}, 401);
      }
      Map<String, dynamic> perfil(int id) => {
            ..._pessoa(id),
            'registos': id == sessao['id'] ? 7 : 1,
            'seguidores': sigo.values.where((s) => s.contains(id)).length,
            'aSeguir': sigo[id]?.length ?? 0,
            'sigo': sigo[sessao['id']]?.contains(id) ?? false,
            'segueMe': sigo[id]?.contains(sessao['id']) ?? false,
          };
      if (segments.length == 3 && segments[2] == 'seguir') {
        final id = int.parse(segments[1]);
        final quem = sigo.putIfAbsent(sessao['id'] as int, () => <int>{});
        if (request.method == 'PUT') {
          quem.add(id);
        } else {
          quem.remove(id);
        }
        return _json(perfil(id));
      }
      if (segments.length == 1) {
        return _json([
          for (final u in utilizadores)
            if (u['admin'] != true) perfil(u['id'] as int)
        ]);
      }
      return _json(perfil(int.parse(segments[1])));
    }

    if (path == '/projetos' && request.method == 'GET') return _json(_projetos);
    if (path == '/disciplinas' && request.method == 'POST') {
      if (sessao?['admin'] != true) {
        return _json(
            {'erro': 'Só um administrador pode gerir as disciplinas.'}, 403);
      }
      final disciplina = {
        'id': _disciplinas.length + 10,
        'nome': body!['nome'],
        'area': body['area'],
        'projetos': 0
      };
      _disciplinas.add(disciplina);
      return _json(disciplina, 201);
    }
    if (segments.length == 2 &&
        segments.first == 'disciplinas' &&
        request.method == 'DELETE') {
      if (sessao?['admin'] != true) {
        return _json(
            {'erro': 'Só um administrador pode gerir as disciplinas.'}, 403);
      }
      _disciplinas.removeWhere((d) => d['id'] == int.parse(segments[1]));
      return http.Response('', 204);
    }
    if (path == '/disciplinas') return _json(_disciplinas);
    if (segments.length == 3 &&
        segments.first == 'projetos' &&
        segments.last == 'capa') {
      final projeto =
          _projetos.firstWhere((p) => p['id'] == int.parse(segments[1]));
      if (projeto['donoId'] != sessao?['id']) {
        return _json({'erro': 'Só o dono pode mudar a capa do projeto.'}, 403);
      }
      projeto['capa'] = body!['caminho'] ??
          '/uploads/capas/${projeto['id']}/capa.${body['extensao']}';
      return _json(projeto);
    }
    if (segments.length == 2 &&
        segments.first == 'projetos' &&
        request.method != 'GET') {
      final id = int.parse(segments[1]);
      final projeto = _projetos.where((p) => p['id'] == id).firstOrNull;
      if (projeto == null) {
        return _json({'erro': 'Projeto não encontrado.'}, 404);
      }
      if (projeto['donoId'] != sessao?['id'] && sessao?['admin'] != true) {
        return _json({'erro': 'Só o dono pode alterar este projeto.'}, 403);
      }
      if (request.method == 'DELETE') {
        _projetos.remove(projeto);
        _notas.removeWhere((n) => n['projetoId'] == id);
        return http.Response('', 204);
      }
      final disciplina = _disciplinas
          .where((d) => d['id'] == body!['disciplinaId'])
          .firstOrNull;
      projeto
        ..['nome'] = body!['nome']
        ..['descricao'] = body['descricao']
        ..['visibilidade'] = body['visibilidade']
        ..['disciplinaId'] = disciplina?['id']
        ..['disciplina'] = disciplina?['nome'];
      return _json(projeto);
    }
    if (path == '/projetos' && request.method == 'POST') {
      final nome = body!['nome'] as String;
      if (_projetos.any(
          (p) => (p['nome'] as String).toLowerCase() == nome.toLowerCase())) {
        return _json({'erro': 'Já existe um projeto com esse nome.'}, 400);
      }
      final disciplina = _disciplinas
          .where((d) => d['id'] == body['disciplinaId'])
          .firstOrNull;
      final projeto = {
        'id': _projetos.length + 1,
        'nome': nome,
        'descricao': body['descricao'],
        'visibilidade': body['visibilidade'],
        'disciplina': disciplina?['nome'],
        'donoId': sessao?['id'],
        'capa': body['capa'],
      };
      _projetos.add(projeto);
      return _json(projeto, 201);
    }

    if (path == '/notas' && request.method == 'GET') return _json(_notas);
    if (path == '/notas' && request.method == 'POST') {
      final projeto =
          _projetos.firstWhere((p) => p['id'] == body!['projetoId']);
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
      final publicacao = _publicacoes.where((p) => p['id'] == id).firstOrNull;
      if (publicacao != null && request.method == 'GET') {
        return _json({'comentarios': <Map<String, dynamic>>[], ...publicacao});
      }
      if (publicacao != null && request.method == 'DELETE') {
        if (sessao?['admin'] != true) {
          return _json(
              {'erro': 'Só podes alterar registos dos teus projetos.'}, 403);
        }
        _publicacoes.remove(publicacao);
        return http.Response('', 204);
      }
      final index = _notas.indexWhere((n) => n['id'] == id);
      if (index == -1) return _json({'erro': 'Nota não encontrada.'}, 404);

      switch (request.method) {
        case 'GET':
          return _json(_notas[index]);
        case 'PUT':
          final projeto = _projetos.firstWhere((p) =>
              p['id'] == (body!['projetoId'] ?? _notas[index]['projetoId']));
          _notas[index] = {
            ..._notas[index],
            'projetoId': projeto['id'],
            'projeto': projeto['nome'],
            'disciplina': projeto['disciplina'],
            'titulo': body!['titulo'],
            'texto': body['texto'],
            'visibilidade': body['visibilidade'],
            'local': body['local'],
            if (body.containsKey('tags')) 'tags': body['tags'],
            if (body.containsKey('latitude')) 'latitude': body['latitude'],
            if (body.containsKey('longitude')) 'longitude': body['longitude'],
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
      'autor': {'id': 99, 'nome': autor, 'foto': null},
    });
  }

  http.Response _json(Object data, [int status = 200]) => http.Response.bytes(
        utf8.encode(jsonEncode(data)),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
}
