import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_api.dart';
import 'package:myday_app/controllers/admin_controller.dart';
import 'package:myday_app/controllers/auth_controller.dart';
import 'package:myday_app/controllers/community_controller.dart';
import 'package:myday_app/controllers/diary_controller.dart';
import 'package:myday_app/controllers/load_status.dart';
import 'package:myday_app/controllers/message_controller.dart';
import 'package:myday_app/controllers/notification_controller.dart';
import 'package:myday_app/controllers/project_controller.dart';
import 'package:myday_app/controllers/settings_controller.dart';
import 'package:myday_app/data/location_service.dart';
import 'package:myday_app/data/pdf_export.dart';
import 'package:myday_app/widgets/follower_stats_card.dart';
import 'package:myday_app/models/people_list.dart';
import 'package:myday_app/models/app_notification.dart';
import 'package:myday_app/models/challenge.dart';
import 'package:myday_app/models/entry.dart';
import 'package:myday_app/models/entry_visibility.dart';
import 'package:myday_app/models/media_file.dart';
import 'package:myday_app/models/photo_choice.dart';
import 'package:myday_app/models/subject.dart';
import 'package:myday_app/models/post.dart';
import 'package:myday_app/models/project.dart';
import 'package:myday_app/models/user.dart';
import 'package:myday_app/utils/app_exception.dart';
import 'package:myday_app/utils/app_images.dart';
import 'package:myday_app/utils/date_formatter.dart';
import 'package:myday_app/utils/translations.dart';
import 'package:myday_app/utils/validators.dart';
import 'package:myday_app/utils/profile_link.dart';

const _email = 'rodrigo@iade.pt';
const _password = 'myday2026';

const _diogo = 'diogomartins@myday.pt';
const _diogoPassword = 'myday123';

AuthController _newAuth(FakeServer server) => AuthController(server.api);

/// Login: a palavra-passe é confirmada pela "API" e a sessão começa logo.
Future<AuthController> _loggedIn(
  FakeServer server, {
  String email = _email,
  String password = _password,
  bool keepSession = false,
}) async {
  final auth = _newAuth(server);
  await auth.login(email, password, keepSession: keepSession);
  return auth;
}

/// A Carla (dona do grupo 2) com sessão noutro telemóvel, já com os projetos e grupos carregados.
Future<(ProjectController, DiaryController)> _carla(FakeServer server) async {
  final api = server.newApi();
  final auth = AuthController(api);
  await auth.login('carlasebastiao@myday.pt', 'myday123');
  final projects = ProjectController(api)..setUser(auth.currentUser);
  final diary = DiaryController(api, LocationService(), projects);
  await projects.load();
  await diary.load();
  return (projects, diary);
}

/// Controladores ligados ao servidor falso, já com os dados carregados.
Future<(ProjectController, DiaryController)> _loaded(FakeServer server,
    [AuthController? auth]) async {
  final api = server.api;
  final projects = ProjectController(api)..setUser(auth?.currentUser);
  final diary = DiaryController(api, LocationService(), projects);
  await projects.load();
  await diary.load();
  return (projects, diary);
}

void main() {
  // Liga o Flutter (para ler as letras do PDF) e usa um armazenamento em
  // memória para as definições durante os testes.
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => SharedPreferences.setMockInitialValues({}));

  group('Validators', () {
    test('rejeita email sem domínio completo', () {
      expect(Validators.email('ana.lopes@iade'), isNotNull);
      expect(Validators.email('ana.lopes@iade.pt'), isNull);
    });

    test('valida o telemóvel', () {
      expect(Validators.phone('912 345 678'), isNull);
      expect(Validators.phone('12345'), isNotNull);
    });
  });

  group('Login (API)', () {
    test('entra logo com a palavra-passe certa e guarda o token', () async {
      final server = FakeServer();
      final auth = _newAuth(server);

      final user = await auth.login(_email, _password);

      expect(user.firstName, 'Rodrigo');
      expect(auth.currentUser?.id, 3);
      expect(server.api.token, 'token-3');
      await server.api.fetchProjects();
      expect(server.lastAuthorization, 'Bearer token-3');
    });

    test('entra com uma conta que só existe na base de dados', () async {
      final auth = await _loggedIn(FakeServer(),
          email: _diogo, password: _diogoPassword);

      expect(auth.currentUser?.name, 'Diogo Martins');
      expect(auth.currentUser?.course, 'Engenharia Informática · IADE');
      expect(auth.isAdmin, isFalse);
    });

    test('a API bloqueia a conta à 3.ª palavra-passe errada', () async {
      final server = FakeServer();
      final auth = _newAuth(server);

      for (var attempt = 1; attempt <= 3; attempt++) {
        await expectLater(
          auth.login(_email, 'errada'),
          throwsA(isA<AppException>()
              .having((e) => e.title, 'title', 'Não foi possível entrar')),
        );
      }
      // Mesmo com a palavra-passe certa continua bloqueada.
      await expectLater(
          auth.login(_email, _password), throwsA(isA<AppException>()));
      expect(auth.currentUser, isNull);
      expect(server.utilizadores.first['tentativas'], 3);
    });

    test('sair apaga o token', () async {
      final server = FakeServer();
      final auth = await _loggedIn(server);

      auth.logout();

      expect(auth.currentUser, isNull);
      expect(server.api.token, isNull);
    });
  });

  group('Sessão guardada no telemóvel', () {
    // Cada teste começa com o armazenamento vazio.
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test(
        'com "Manter sessão iniciada" guarda o token; ao abrir a app outra vez entra sem palavra-passe',
        () async {
      final server = FakeServer();
      final auth = await _loggedIn(server, keepSession: true);
      await auth.storageDone;
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AuthController.tokenKey), 'token-3');

      // A app fecha e abre: controlador novo, outra ligação ao mesmo servidor.
      final reopened = AuthController(server.newApi());
      final restored = await reopened.restoreSession();

      expect(restored, isTrue);
      expect(reopened.currentUser?.id, 3);
      expect(reopened.currentUser?.firstName, 'Rodrigo');
    });

    test('sem "Manter sessão iniciada" (por defeito) o token não fica guardado',
        () async {
      final server = FakeServer();
      final auth = await _loggedIn(server);
      await auth.storageDone;

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AuthController.tokenKey), isNull);
      expect(await AuthController(server.newApi()).restoreSession(), isFalse);
    });

    test('sem token guardado não entra', () async {
      final auth = _newAuth(FakeServer());

      expect(await auth.restoreSession(), isFalse);
      expect(auth.currentUser, isNull);
    });

    test('terminar sessão apaga o token guardado', () async {
      final server = FakeServer();
      final auth = await _loggedIn(server, keepSession: true);

      auth.logout();
      await auth.storageDone;

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AuthController.tokenKey), isNull);
      expect(await AuthController(server.newApi()).restoreSession(), isFalse);
    });

    test('um token guardado que a API já não aceita é apagado', () async {
      SharedPreferences.setMockInitialValues(
          {AuthController.tokenKey: 'token-999'});
      final server = FakeServer();
      final auth = _newAuth(server);

      expect(await auth.restoreSession(), isFalse);
      await auth.storageDone;

      expect(auth.currentUser, isNull);
      expect(server.api.token, isNull);
      // Ao abrir a app não há aviso de "sessão terminada": vai só para as Boas-vindas.
      expect(auth.takeSessionExpired(), isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AuthController.tokenKey), isNull);
    });

    test(
        'sem ligação ao servidor não entra, mas o token fica para a próxima vez',
        () async {
      SharedPreferences.setMockInitialValues(
          {AuthController.tokenKey: 'token-3'});
      final server = FakeServer()..offline = true;
      final auth = _newAuth(server);

      expect(await auth.restoreSession(), isFalse);
      expect(server.api.token, isNull);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AuthController.tokenKey), 'token-3');
    });

    test('quando a API responde 401 a sessão termina e a app sabe que expirou',
        () async {
      final server = FakeServer();
      final auth = await _loggedIn(server, keepSession: true);

      // O token deixa de valer (por exemplo, passaram as 8 horas).
      server.api.token = 'token-999';
      await expectLater(
        server.api.fetchCurrentUser(),
        throwsA(isA<AppException>()
            .having((e) => e.title, 'title', 'Sessão terminada')),
      );
      await auth.storageDone;

      expect(auth.currentUser, isNull);
      expect(server.api.token, isNull);
      expect(auth.takeSessionExpired(), isTrue);
      // Só avisa uma vez.
      expect(auth.takeSessionExpired(), isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AuthController.tokenKey), isNull);
    });

    test('a palavra-passe errada no Entrar não conta como sessão terminada',
        () async {
      final auth = _newAuth(FakeServer());

      await expectLater(
        auth.login(_email, 'errada'),
        throwsA(isA<AppException>()
            .having((e) => e.title, 'title', 'Não foi possível entrar')),
      );
      expect(auth.takeSessionExpired(), isFalse);
    });
  });

  group('Editar o perfil e mudar a palavra-passe', () {
    test('muda o nome, o curso e a instituição; o email e os contadores ficam',
        () async {
      final server = FakeServer();
      final auth = await _loggedIn(server);
      auth.currentUser!.followers = 7;

      final updated = await auth.updateProfile(
          name: 'Rodrigo R.', course: 'Design', institution: 'IADE');

      expect(updated.name, 'Rodrigo R.');
      expect(updated.course, 'Design · IADE');
      expect(updated.courseName, 'Design');
      expect(updated.institution, 'IADE');
      expect(updated.email, 'rodrigo@iade.pt');
      expect(updated.followers, 7);
      expect(auth.currentUser, same(updated));
    });

    test('curso vazio fica sem curso', () async {
      final server = FakeServer();
      final auth = await _loggedIn(server);

      final updated = await auth.updateProfile(
          name: 'Rodrigo Rodrigues', course: '', institution: '');
      expect(updated.course, 'Sem curso indicado');
    });

    test('o nome é obrigatório', () async {
      final auth = await _loggedIn(FakeServer());

      await expectLater(
        auth.updateProfile(name: '  ', course: '', institution: ''),
        throwsA(isA<AppException>()
            .having((e) => e.title, 'title', 'Falta o nome')),
      );
    });

    test('muda a palavra-passe e depois entra com a nova', () async {
      final server = FakeServer();
      final auth = await _loggedIn(server);

      await auth.changePassword(current: _password, newPassword: 'nova2026x');
      auth.logout();

      await expectLater(
          auth.login(_email, _password), throwsA(isA<AppException>()));
      final user = await auth.login(_email, 'nova2026x');
      expect(user.id, 3);
    });

    test('a palavra-passe atual errada não termina a sessão', () async {
      final server = FakeServer();
      final auth = await _loggedIn(server);

      await expectLater(
        auth.changePassword(current: 'errada123', newPassword: 'nova2026x'),
        throwsA(isA<AppException>().having(
            (e) => e.message, 'message', 'A palavra-passe atual está errada.')),
      );
      expect(auth.currentUser, isNotNull);
      expect(auth.takeSessionExpired(), isFalse);
    });

    test(
        'a nova palavra-passe tem de ter 8 caracteres e ser diferente da atual',
        () async {
      final auth = await _loggedIn(FakeServer());

      await expectLater(
          auth.changePassword(current: _password, newPassword: '123'),
          throwsA(isA<AppException>()));
      await expectLater(
          auth.changePassword(current: _password, newPassword: _password),
          throwsA(isA<AppException>()));
    });
  });

  group('Apagar comentários e mensagens privadas', () {
    test(
        'quem escreveu apaga o seu comentário; os outros (sem serem donos do registo) não',
        () async {
      final server = FakeServer();
      // O Diogo comenta um registo do Rodrigo.
      final diogo =
          await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final (_, diogoDiary) = await _loaded(server, diogo);
      final entry = (await server.api.fetchEntries()).first;
      await diogoDiary.addComment(entry, 'Bom resumo!');
      final comment = entry.comments.single;
      expect(diogoDiary.canDeleteComment(entry, comment), isTrue);

      await diogoDiary.deleteComment(entry, comment);
      expect(entry.comments, isEmpty);
      expect(entry.commentsCount, 0);
    });

    test('o dono do registo apaga o comentário de outra pessoa', () async {
      final server = FakeServer();
      final diogo =
          await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final (_, diogoDiary) = await _loaded(server, diogo);
      final entry = (await server.api.fetchEntries()).first;
      await diogoDiary.addComment(entry, 'Comentário do Diogo');

      // O Rodrigo (dono do projeto Cálculo I) noutro telemóvel.
      final rodrigoApi = server.newApi();
      final rodrigo = AuthController(rodrigoApi);
      await rodrigo.login(_email, _password);
      final rodrigoProjects = ProjectController(rodrigoApi)
        ..setUser(rodrigo.currentUser);
      final rodrigoDiary =
          DiaryController(rodrigoApi, LocationService(), rodrigoProjects);
      await rodrigoProjects.load();
      await rodrigoDiary.load();
      final mine = rodrigoDiary.entryById(entry.id)!;
      await rodrigoDiary.loadComments(mine);
      final comment = mine.comments.single;
      expect(rodrigoDiary.canDeleteComment(mine, comment), isTrue);

      await rodrigoDiary.deleteComment(mine, comment);
      expect(mine.comments, isEmpty);
    });

    test('apagar uma mensagem privada que enviei; a de outra pessoa não',
        () async {
      final server = FakeServer();
      final diogo =
          await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final messages = MessageController(server.api, diogo);
      await messages.load();
      // A Carla (id 1) já tem conversa com o Diogo.
      final contact =
          messages.conversations.firstWhere((c) => c.contact.id == 1).contact;

      await messages.send(contact, 'Vou apagar isto');
      final sent = messages.messagesWith(contact).last;
      await messages.deleteMessage(sent);
      expect(
          messages.messagesWith(contact).any((m) => m.id == sent.id), isFalse);

      // A mensagem 1 foi a Carla que enviou ao Diogo.
      final received =
          messages.messagesWith(contact).firstWhere((m) => m.senderId == 1);
      await expectLater(
          messages.deleteMessage(received), throwsA(isA<AppException>()));
    });
  });

  group('Editar e apagar projetos', () {
    test('o dono edita o nome, a descrição, a visibilidade e tira a disciplina',
        () async {
      final server = FakeServer();
      final (projects, _) = await _loaded(server, await _loggedIn(server));
      final project = projects.projectNamed('Cálculo I')!;

      final updated = await projects.updateProject(
        project,
        name: 'Cálculo II',
        description: 'Integrais.',
        visibility: EntryVisibility.private,
      );

      expect(updated.name, 'Cálculo II');
      expect(updated.description, 'Integrais.');
      expect(updated.visibility, EntryVisibility.private);
      expect(updated.disciplineId, isNull);
      expect(projects.projectNamed('Cálculo II'), isNotNull);
      expect(projects.projectNamed('Cálculo I'), isNull);
    });

    test('não deixa dar a um projeto o nome de outro', () async {
      final server = FakeServer();
      final (projects, _) = await _loaded(server, await _loggedIn(server));

      await expectLater(
        projects.updateProject(
          projects.projectNamed('Cálculo I')!,
          name: 'bases de dados',
          description: '',
          visibility: EntryVisibility.public,
        ),
        throwsA(isA<AppException>()
            .having((e) => e.title, 'title', 'Projeto repetido')),
      );
    });

    test('manter o mesmo nome não conta como repetido', () async {
      final server = FakeServer();
      final (projects, _) = await _loaded(server, await _loggedIn(server));
      final project = projects.projectNamed('Cálculo I')!;

      final updated = await projects.updateProject(
        project,
        name: 'Cálculo I',
        description: 'Outra descrição.',
        visibility: EntryVisibility.public,
      );
      expect(updated.description, 'Outra descrição.');
    });

    test('apagar um projeto tira-o da lista e os registos dele saem do diário',
        () async {
      final server = FakeServer();
      final (projects, diary) = await _loaded(server, await _loggedIn(server));
      expect(diary.entriesForProject('Cálculo I'), isNotEmpty);

      await projects.deleteProject(projects.projectNamed('Cálculo I')!);
      await diary.load();

      expect(projects.projectNamed('Cálculo I'), isNull);
      expect(diary.entriesForProject('Cálculo I'), isEmpty);
    });

    test('o convidado não edita nem apaga projetos', () async {
      final server = FakeServer();
      final auth = _newAuth(server)..continueAsGuest();
      final (projects, _) = await _loaded(server, auth);
      final project = projects.allProjects.first;

      await expectLater(
        projects.deleteProject(project),
        throwsA(isA<AppException>()
            .having((e) => e.title, 'title', 'Projeto de outra pessoa')),
      );
    });
  });

  group('Convidado e administrador', () {
    test('o convidado entra sem conta', () {
      final auth = _newAuth(FakeServer());

      auth.continueAsGuest();

      expect(auth.isGuest, isTrue);
      expect(auth.currentUser?.id, isNull);
    });

    test('o administrador vê os totais e desbloqueia uma conta bloqueada',
        () async {
      final server = FakeServer();
      final student = _newAuth(server);
      for (var attempt = 0;
          attempt < AuthController.maxLoginAttempts;
          attempt++) {
        await expectLater(
            student.login(_email, 'errada'), throwsA(isA<AppException>()));
      }

      final auth = await _loggedIn(server,
          email: 'admin@iade.pt', password: 'admin2026');
      expect(auth.isAdmin, isTrue);
      final admin = AdminController(server.api, auth);
      await admin.load();

      expect(admin.status, LoadStatus.success);
      expect(admin.summary?.users, server.utilizadores.length);
      expect(admin.summary?.blocked, 1);
      expect(admin.users.any((user) => user.isAdmin), isFalse,
          reason: 'a própria conta não aparece');
      final rodrigo = admin.lockedUsers.single;
      expect(rodrigo.email, _email);

      await admin.unlockUser(rodrigo);
      expect(admin.lockedUsers, isEmpty);
      expect(admin.summary?.blocked, 0);
      await student.login(_email, _password);
      expect(student.currentUser?.id, 3);
    });

    test('o administrador termina e reabre um desafio', () async {
      final server = FakeServer();
      final auth = await _loggedIn(server,
          email: 'admin@iade.pt', password: 'admin2026');
      final admin = AdminController(server.api, auth);
      await admin.load();
      final challenge = admin.challenges.first;
      expect(challenge.status, ChallengeStatus.active);

      final finished = await admin.changeChallengeStatus(
          challenge, ChallengeStatus.finished);
      expect(finished.status, ChallengeStatus.finished);
      expect(admin.challenges.first.status, ChallengeStatus.finished);

      final reopened =
          await admin.changeChallengeStatus(finished, ChallengeStatus.active);
      expect(reopened.status, ChallengeStatus.active);

      // Não se volta a "agendado".
      await expectLater(
        admin.changeChallengeStatus(reopened, ChallengeStatus.scheduled),
        throwsA(isA<AppException>()),
      );
    });

    test('o administrador cria e apaga disciplinas', () async {
      final server = FakeServer();
      final auth = await _loggedIn(server,
          email: 'admin@iade.pt', password: 'admin2026');
      final admin = AdminController(server.api, auth);
      await admin.load();
      expect(admin.disciplines.length, 2);

      final physics =
          await admin.createDiscipline(name: 'Física I', area: 'Ciências');
      expect(admin.disciplines.map((d) => d.name), contains('Física I'));

      // Uma disciplina com projetos não se apaga.
      final databases =
          admin.disciplines.firstWhere((d) => d.name == 'Bases de Dados');
      await expectLater(
          admin.deleteDiscipline(databases), throwsA(isA<AppException>()));

      await admin.deleteDiscipline(physics);
      expect(admin.disciplines.map((d) => d.name), isNot(contains('Física I')));
    });

    test('o administrador vê a estatística dos seguidores', () async {
      final server = FakeServer();
      final auth = await _loggedIn(server,
          email: 'admin@iade.pt', password: 'admin2026');
      final admin = AdminController(server.api, auth);
      await admin.load();

      final stats = admin.followerStats!;
      expect(stats.total, 13);
      expect(stats.rows.length, 6);
      expect(stats.rows.first.absolute, 3);
      expect(stats.rows.last.cumulative, 13);
      expect(stats.mode, 1);
      expect(stats.quartiles, [1, 1, 2]);
      expect(stats.outliers.map((outlier) => outlier.name),
          ['Lurdes Ferraz', 'Catarina Lopes']);
      expect(stats.outliers.first.followers, 6);
      expect(stats.outlierLimit, 3.5);
      expect(stats.maxValue, 6);

      // Os números aparecem como na tabela: com vírgula e duas casas decimais.
      expect(AdminFollowerStatsCard.formatNumber(stats.mean), '1,69');
      expect(AdminFollowerStatsCard.formatNumber(stats.median), '1');
      expect(
          AdminFollowerStatsCard.formatNumber(stats.standardDeviation), '1,81');
      expect(AdminFollowerStatsCard.formatPercent(stats.rows.first.relative),
          '23,1 %');
    });

    test('o administrador bloqueia uma conta e pesquisa contas', () async {
      final server = FakeServer();
      final auth = await _loggedIn(server,
          email: 'admin@iade.pt', password: 'admin2026');
      final admin = AdminController(server.api, auth);
      await admin.load();

      admin.search('diogo');
      final diogo = admin.filteredUsers.single;
      await admin.blockUser(diogo);

      expect(admin.isLocked(diogo), isTrue);
      await expectLater(_newAuth(server).login(_diogo, _diogoPassword),
          throwsA(isA<AppException>()));
    });

    test('o administrador remove uma publicação', () async {
      final server = FakeServer();
      final auth = await _loggedIn(server,
          email: 'admin@iade.pt', password: 'admin2026');
      final admin = AdminController(server.api, auth);
      await admin.load();
      final before = admin.posts.length;
      final post = admin.posts.first;

      await admin.removePost(post);

      expect(admin.posts.length, before - 1);
      expect(admin.posts.any((p) => p.id == post.id), isFalse);
    });

    test('o administrador lança desafios; um estudante não', () async {
      final server = FakeServer();
      final auth = await _loggedIn(server,
          email: 'admin@iade.pt', password: 'admin2026');
      final admin = AdminController(server.api, auth);
      await admin.load();
      expect(admin.challenges.first.status, ChallengeStatus.active);
      expect(admin.challenges.first.participants, 4);

      await admin.createChallenge(
        title: 'Janeiro de revisões',
        description: 'Uma nota por dia',
        start: DateTime(2027, 1, 4),
        end: DateTime(2027, 1, 31),
      );
      expect(admin.challenges.first.title, 'Janeiro de revisões');
      expect(admin.challenges.first.creator, 'Admin MyDay');

      final studentAuth = await _loggedIn(FakeServer());
      final notAdmin = AdminController(server.api, studentAuth);
      await notAdmin.load();
      expect(notAdmin.status, LoadStatus.error);
      await expectLater(
        notAdmin.createChallenge(
            title: 'x',
            description: '',
            start: DateTime(2027),
            end: DateTime(2027)),
        throwsA(isA<AppException>()),
      );
    });
  });

  group('Registo', () {
    test('cria a conta na base de dados e entra logo', () async {
      final server = FakeServer();
      final auth = _newAuth(server);

      await auth.register(
        name: 'Marta Silva',
        email: 'Marta@iade.pt',
        password: 'segredo123',
        course: 'Design · IADE',
      );

      final marta =
          server.utilizadores.firstWhere((u) => u['email'] == 'marta@iade.pt');
      expect(marta['curso'], 'Design');
      expect(marta['instituicao'], 'IADE');
      expect(auth.currentUser?.firstName, 'Marta');
      expect(server.api.token, isNotNull);
    });

    test('não cria contas com um email que já existe', () async {
      final auth = _newAuth(FakeServer());

      await expectLater(
        auth.register(
            name: 'Outro Rodrigo',
            email: _email,
            password: 'segredo123',
            course: 'Design · IADE'),
        throwsA(isA<AppException>().having((e) => e.message, 'message',
            'Já existe uma conta com este email.')),
      );
      expect(auth.currentUser, isNull);
    });
  });

  group('DiaryController (API)', () {
    test('carrega os registos da API e passa a success', () async {
      final (_, diary) = await _loaded(FakeServer());

      expect(diary.status, LoadStatus.success);
      expect(diary.entries, hasLength(12));
      expect(diary.entries.first.project, 'Cálculo I');
    });

    test('com a API em baixo fica em erro com uma mensagem', () async {
      final server = FakeServer()..offline = true;
      final (projects, diary) = await _loaded(server);

      expect(projects.status, LoadStatus.error);
      expect(diary.status, LoadStatus.error);
      expect(diary.errorMessage, contains('npm run dev'));
    });

    test(
        'o Diário agrupa os registos por dia, do mais recente para o mais antigo',
        () async {
      final (_, diary) = await _loaded(FakeServer());

      final days = diary.entriesByDay;
      expect(days.expand((day) => day), hasLength(diary.entries.length));
      for (final day in days) {
        expect(
            day.every((entry) =>
                DateFormatter.isSameDay(entry.createdAt, day.first.createdAt)),
            isTrue);
      }
      for (var i = 1; i < days.length; i++) {
        expect(days[i].first.createdAt.isBefore(days[i - 1].first.createdAt),
            isTrue);
      }
    });

    test('criar, editar e apagar um registo (CRUD)', () async {
      final (_, diary) = await _loaded(FakeServer());

      final entry = await diary.addEntry(
        title: '  Joins em SQL ',
        text: 'Junções no WHERE.',
        project: 'Bases de Dados',
        visibility: EntryVisibility.private,
        tags: const ['sql'],
      );
      expect(entry.title, 'Joins em SQL');
      // Sem fotos, o registo não tem imagem (não repete a da disciplina).
      expect(entry.imagePath, isNull);
      expect(diary.entryById(entry.id), isNotNull);

      final edited = await diary.updateEntry(
        entry,
        title: 'Joins no WHERE',
        text: 'FROM a, b WHERE a.id = b.a_id',
        project: 'Bases de Dados',
        visibility: EntryVisibility.public,
        tags: const ['sql'],
      );
      expect(diary.entryById(entry.id)!.title, 'Joins no WHERE');
      expect(edited.visibility, EntryVisibility.public);

      await diary.deleteEntry(edited);
      expect(diary.entryById(entry.id), isNull);
    });

    test('não cria registos num projeto que não existe', () async {
      final (_, diary) = await _loaded(FakeServer());

      expect(
        () => diary.addEntry(
          title: 'x',
          text: 'y',
          project: 'Inexistente',
          visibility: EntryVisibility.private,
          tags: const [],
        ),
        throwsA(isA<AppException>()),
      );
    });

    test('carrega os comentários de um registo', () async {
      final server = FakeServer();
      server.addComment(1, 'Carla Mendes', 'Boa explicação!');
      final (_, diary) = await _loaded(server);
      final entry = diary.entryById('1')!;

      await diary.loadComments(entry);

      expect(diary.entryById('1')!.comments.single.authorName, 'Carla Mendes');
    });
  });

  group('Dias seguidos', () {
    test(
        '12 dias com registos dão 12 dias seguidos e a próxima recompensa é aos 14',
        () async {
      final (_, diary) = await _loaded(FakeServer());

      expect(diary.currentStreak, 12);
      expect(diary.bestStreak, 12);
      expect(diary.nextReward?.days, 14);
    });

    test('os registos de um projeto são filtrados pelo nome', () async {
      final (_, diary) = await _loaded(FakeServer());

      final entries = diary.entriesForProject('Cálculo I');

      expect(entries, isNotEmpty);
      expect(entries.every((entry) => entry.project == 'Cálculo I'), isTrue);
      expect(diary.projectNamed('Cálculo I'), isNotNull);
    });
  });

  group('Mensagens (API)', () {
    Future<(MessageController, FakeServer)> diogo() async {
      final server = FakeServer();
      final auth =
          await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final messages = MessageController(server.api, auth);
      await messages.load();
      return (messages, server);
    }

    test('mostra as conversas do utilizador, a mais recente primeiro',
        () async {
      final (messages, _) = await diogo();

      final conversations = messages.conversations;

      expect(conversations.map((c) => c.contact.name),
          ['Tiago Moreira', 'Carla Sebastião']);
      expect(conversations.first.unread, 1);
      expect(conversations.first.contact.photoUrl,
          '/uploads/fotos/tiagomoreira.jpg');
      expect(messages.unreadCount, 1);
    });

    test('abrir a conversa marca as mensagens como lidas na base de dados',
        () async {
      final (messages, _) = await diogo();
      final tiago = messages.conversations.first.contact;

      await messages.markAsRead(tiago);
      expect(messages.unreadCount, 0);

      await messages.load();
      expect(messages.unreadCount, 0);
    });

    test('enviar uma mensagem acrescenta-a à conversa', () async {
      final (messages, _) = await diogo();
      final tiago = messages.conversations.first.contact;
      final before = messages.messagesWith(tiago).length;

      await messages.send(tiago, '  Tenho, envio-te já!  ');

      final conversation = messages.messagesWith(tiago);
      expect(conversation.length, before + 1);
      expect(conversation.last.text, 'Tenho, envio-te já!');
    });

    test('quem cria um grupo é o dono e só o dono junta ou tira pessoas',
        () async {
      final server = FakeServer();
      final auth = await _loggedIn(server);
      final (projects, _) = await _loaded(server, auth);

      final group = await projects.createGroup(
          name: '  Grupo de PDM ', description: 'Estudar Flutter');
      expect(group.name, 'Grupo de PDM');
      expect(group.owner.isSamePerson(auth.currentUser!), isTrue);
      await expectLater(projects.createGroup(name: '   ', description: ''),
          throwsA(isA<AppException>()));

      // As pessoas que ainda não estão no grupo, para o dono escolher.
      final outside = await projects.peopleOutside(group);
      expect(outside.any((person) => person.isSamePerson(auth.currentUser!)),
          isFalse);
      final person = outside.first;

      final withPerson = await projects.addMember(group, person);
      expect(withPerson.hasMember(person), isTrue);
      expect(projects.groupById(group.id)!.membersCount, 2);

      final withoutPerson = await projects.removeMember(withPerson, person);
      expect(withoutPerson.hasMember(person), isFalse);

      // Num grupo em que não é dono (o grupo 1), a API recusa.
      final notMine = projects.groupById(1)!;
      await expectLater(
          projects.addMember(notMine, person), throwsA(isA<AppException>()));
    });

    test('os membros conversam no grupo e quem não é membro não entra',
        () async {
      final (messages, server) = await diogo();

      // O Diogo (id 8) é membro do grupo 2.
      await messages.sendToGroup(2, '  Amanhã estudamos às 18h?  ');
      expect(messages.groupMessages(2).single.text, 'Amanhã estudamos às 18h?');
      expect(messages.groupMessages(2).single.author.name, 'Diogo Martins');

      // O Rodrigo (id 3) também é membro e vê a mensagem do Diogo, noutro telemóvel.
      final rodrigoApi = server.newApi();
      final rodrigoAuth = AuthController(rodrigoApi);
      await rodrigoAuth.login(_email, _password);
      final rodrigo = MessageController(rodrigoApi, rodrigoAuth);
      await rodrigo.loadGroupMessages(2);
      expect(rodrigo.groupMessages(2).length, 1);

      // Ninguém do grupo 1 é o Rodrigo: a API recusa.
      await expectLater(
          rodrigo.loadGroupMessages(1), throwsA(isA<AppException>()));
    });

    test('as mensagens novas do grupo contam até a conversa ser aberta',
        () async {
      final (diogoMessages, server) = await diogo();
      // O Rodrigo entra noutro telemóvel (outra ligação à mesma API).
      final rodrigoApi = server.newApi();
      final rodrigoAuth = AuthController(rodrigoApi);
      await rodrigoAuth.login(_email, _password);
      final rodrigo = MessageController(rodrigoApi, rodrigoAuth);
      await rodrigo.refreshGroups([2]);
      expect(rodrigo.groupUnread(2), 0);

      // O Diogo escreve no grupo 2; o Rodrigo vê-a como nova.
      await diogoMessages.sendToGroup(2, 'Já marcaram a sala?');
      await rodrigo.refreshGroups([2]);
      expect(rodrigo.groupUnread(2), 1);
      // As mensagens que o próprio escreve não contam como novas.
      expect(diogoMessages.groupUnread(2), 0);

      // Abrir a conversa marca-as como vistas.
      await rodrigo.markGroupAsRead(2);
      expect(rodrigo.groupUnread(2), 0);
    });

    test('as conversas dos grupos contam no ponto vermelho das Mensagens',
        () async {
      final (diogoMessages, server) = await diogo();
      final rodrigoApi = server.newApi();
      final rodrigoAuth = AuthController(rodrigoApi);
      await rodrigoAuth.login(_email, _password);
      final rodrigo = MessageController(rodrigoApi, rodrigoAuth);
      await rodrigo.refreshGroups([2]);
      final before = rodrigo.unreadCount;

      await diogoMessages.sendToGroup(2, 'Levem o portátil amanhã.');
      await rodrigo.refreshGroups([2]);
      expect(rodrigo.unreadCount, before + 1);
      expect(rodrigo.lastGroupMessage(2)?.text, 'Levem o portátil amanhã.');

      await rodrigo.markGroupAsRead(2);
      expect(rodrigo.unreadCount, before);
    });

    test('as mensagens novas aparecem sem sair da app', () async {
      final (messages, server) = await diogo();
      final before = messages.unreadCount;

      // A Inês (id 14) escreve ao Diogo (id 8) noutro telemóvel.
      server.receiveMessage(from: 14, to: 8, text: 'Já viste o exercício 6?');
      await messages.refresh();

      expect(messages.unreadCount, before + 1);
      expect(messages.conversations.first.lastMessage.text,
          'Já viste o exercício 6?');
    });

    test('não envia mensagens vazias e mostra as pessoas da base de dados',
        () async {
      final (messages, _) = await diogo();
      final tiago = messages.conversations.first.contact;
      final before = messages.messagesWith(tiago).length;

      await messages.send(tiago, '   ');

      expect(messages.messagesWith(tiago).length, before);
      expect(messages.contacts.map((u) => u.name), contains('Inês Fonseca'));
      expect(messages.contacts.any((u) => u.name == 'Diogo Martins'), isFalse);
    });
  });

  group('Grupos de estudo (API)', () {
    test('entrar e sair de um grupo', () async {
      final server = FakeServer();
      final auth =
          await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final (projects, _) = await _loaded(server, auth);
      final diogo = auth.currentUser!;

      expect(
          projects.myGroups.map((g) => g.name), ['Estudo de Bases de Dados']);
      final quimica = projects.groups.firstWhere((group) => group.id == 1);

      await projects.joinGroup(quimica, diogo);
      expect(projects.groupById(1)!.hasMember(diogo), isTrue);

      await projects.leaveGroup(projects.groupById(1)!, diogo);
      expect(projects.groupById(1)!.hasMember(diogo), isFalse);
    });

    test(
        'o grupo mostra os projetos partilhados e o lembrete; o dono não pode sair',
        () async {
      final server = FakeServer();
      final auth =
          await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final (projects, _) = await _loaded(server, auth);
      final bd = projects.groupById(2)!;

      expect(bd.membersCount, 3);
      expect(bd.sharedProjects, 3);
      expect(bd.owner.name, 'Carla Sebastião');
      await expectLater(
          projects.leaveGroup(bd, bd.owner), throwsA(isA<AppException>()));

      // O lembrete é do grupo inteiro: só o dono (Carla) o liga e desliga.
      await expectLater(
        projects.toggleReminder(bd),
        throwsA(isA<AppException>()
            .having((e) => e.title, 'title', 'Sem permissão')),
      );
      final (carlaProjects, _) = await _carla(server);
      final updated =
          await carlaProjects.toggleReminder(carlaProjects.groupById(2)!);
      expect(updated.reminder!.isActive, isFalse);
    });

    test('o dono edita e apaga o grupo; os outros membros não', () async {
      final server = FakeServer();
      final diogo =
          await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final (diogoProjects, _) = await _loaded(server, diogo);
      await expectLater(
        diogoProjects.updateGroup(diogoProjects.groupById(2)!,
            name: 'Outro', description: ''),
        throwsA(isA<AppException>()),
      );
      await expectLater(diogoProjects.deleteGroup(diogoProjects.groupById(2)!),
          throwsA(isA<AppException>()));

      final (projects, _) = await _carla(server);
      final updated = await projects.updateGroup(projects.groupById(2)!,
          name: 'BD · Teste', description: 'Nova.');
      expect(updated.name, 'BD · Teste');
      expect(updated.description, 'Nova.');

      await projects.deleteGroup(updated);
      expect(projects.groupById(2), isNull);
    });

    test('mensagens do grupo: cada um apaga as suas; o dono apaga qualquer uma',
        () async {
      final server = FakeServer();
      final diogo =
          await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final diogoMessages = MessageController(server.api, diogo);
      // A Carla (dona do grupo) noutro telemóvel.
      final carlaApi = server.newApi();
      final carla = AuthController(carlaApi);
      await carla.login('carlasebastiao@myday.pt', 'myday123');
      final carlaMessages = MessageController(carlaApi, carla);

      await carlaMessages.sendToGroup(2, 'mensagem da Carla');
      await diogoMessages.sendToGroup(2, 'mensagem do Diogo');
      final fromCarla = diogoMessages
          .groupMessages(2)
          .firstWhere((m) => m.text == 'mensagem da Carla');
      final fromDiogo = diogoMessages
          .groupMessages(2)
          .firstWhere((m) => m.text == 'mensagem do Diogo');

      // O Diogo não apaga a mensagem da Carla, mas apaga a sua.
      await expectLater(diogoMessages.deleteGroupMessage(2, fromCarla),
          throwsA(isA<AppException>()));
      await diogoMessages.deleteGroupMessage(2, fromDiogo);
      expect(diogoMessages.groupMessages(2).any((m) => m.id == fromDiogo.id),
          isFalse);

      // A dona apaga a mensagem que quiser.
      await carlaMessages.loadGroupMessages(2);
      await carlaMessages.deleteGroupMessage(2, fromCarla);
      await diogoMessages.loadGroupMessages(2);
      expect(diogoMessages.groupMessages(2), isEmpty);
    });

    test('o convidado não vê grupos', () async {
      final server = FakeServer();
      final auth = _newAuth(server)..continueAsGuest();
      final (projects, _) = await _loaded(server, auth);

      expect(projects.groups, isEmpty);
    });
  });

  group('Comunidade (API)', () {
    test('em "A seguir" aparece a publicação de quem o Diogo segue', () async {
      final server = FakeServer();
      await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final community = CommunityController(server.api);

      await community.load();

      expect(community.status, LoadStatus.success);
      final post = community.posts.single;
      expect(post.author.name, 'Inês Fonseca');
      expect(post.author.course, 'Química · FCUL');
      expect(post.commentsCount, 4);
      expect(community.challenge?.title,
          'Explica um conceito em 60 segundos de vídeo');
    });

    test('o convidado só vê o que é público', () async {
      final server = FakeServer();
      final community = CommunityController(server.api);

      await community.setFeed(CommunityFeed.discover);

      expect(community.posts.map((p) => p.visibility),
          everyElement(EntryVisibility.public));
    });

    test('o convidado vê os projetos públicos mas não os pode alterar',
        () async {
      final server = FakeServer();
      final auth = _newAuth(server)..continueAsGuest();
      final (projects, _) = await _loaded(server, auth);

      expect(projects.myProjects, isNotEmpty);
      expect(projects.myProjects.any(projects.canEdit), isFalse);
    });

    test('favoritar e participar no desafio ficam na base de dados', () async {
      final server = FakeServer();
      await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final community = CommunityController(server.api);
      await community.load();
      final post = community.posts.single;

      await community.toggleFavorite(post);
      expect(post.isFavorite, isTrue);
      expect(post.favoritesCount, 1);

      await community.joinChallenge();
      expect(server.participacoes, contains((8, 3)));
    });

    test(
        'Descobrir mostra quem te segue e ainda não segues; seguir tira-o da lista',
        () async {
      final server = FakeServer();
      await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final community = CommunityController(server.api);

      await community.setFeed(CommunityFeed.discover);
      expect(community.followersToFollowBack.map((p) => p.name),
          ['Tiago Moreira']);

      await community.follow(community.followersToFollowBack.single);
      expect(community.followersToFollowBack, isEmpty);
      expect(server.sigo[8], contains(14));
    });

    test(
        'Descobrir mostra pessoas de todas as instituições; seguir e deixar de seguir',
        () async {
      final server = FakeServer();
      await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final community = CommunityController(server.api);
      await community.setFeed(CommunityFeed.discover);

      // O Diogo é do IADE e vê também pessoas da FCUL.
      final people = await community.loadPeople();
      final ines = people.firstWhere((person) => person.name == 'Inês Fonseca');
      expect(ines.course, contains('FCUL'));
      expect(ines.iFollow, isTrue);

      await community.changeFollowing(ines, false);
      expect(community.peopleToDiscover.map((person) => person.name),
          contains('Inês Fonseca'));
      expect(server.sigo[8], isNot(contains(9)));

      await community.changeFollowing(ines, true);
      expect(community.peopleToDiscover.map((person) => person.name),
          isNot(contains('Inês Fonseca')));
      expect(server.sigo[8], contains(9));
    });

    test('as listas de pessoas filtram seguidores, quem sigo e a pesquisa',
        () async {
      final server = FakeServer();
      final auth =
          await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final community = CommunityController(server.api);
      final me = auth.currentUser;
      final everyone = await community.loadPeople();

      String names(List<User> people) =>
          people.map((person) => person.name).join(', ');

      // O Tiago segue o Diogo; o Diogo segue a Inês.
      expect(
          names(community.filterPeople(everyone, PeopleList.followers, me: me)),
          'Tiago Moreira');
      expect(
          names(community.filterPeople(everyone, PeopleList.following, me: me)),
          'Inês Fonseca');

      // Todas as pessoas, sem o próprio, e a pesquisa por instituição.
      final all = community.filterPeople(everyone, PeopleList.everyone, me: me);
      expect(all.any((person) => person.isSamePerson(me!)), isFalse);
      final fcul = community.filterPeople(everyone, PeopleList.everyone,
          query: 'fcul', me: me);
      expect(fcul, isNotEmpty);
      expect(fcul.every((person) => person.course.contains('FCUL')), isTrue);
      expect(
          community.filterPeople(everyone, PeopleList.everyone,
              query: 'zzz', me: me),
          isEmpty);
    });

    test('o separador Grupos mostra os grupos e não publicações', () async {
      final server = FakeServer();
      await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final community = CommunityController(server.api);

      await community.setFeed(CommunityFeed.groups);

      expect(community.posts, isEmpty);
      expect(community.groups, isNotEmpty);
    });

    test('uma publicação abre como registo com o mesmo id e título', () async {
      final server = FakeServer();
      await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final community = CommunityController(server.api);
      await community.load();
      final post = community.posts.first;

      final entry = post.toEntry();

      expect(entry.id, '${post.id}');
      expect(entry.title, post.title);
      expect(entry.author, post.author);
    });

    test('depois de participar, o desafio fica "A participar"', () async {
      final server = FakeServer();
      await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final community = CommunityController(server.api);
      await community.load();
      expect(community.challenge!.isParticipating, isFalse);

      await community.joinChallenge();
      expect(community.challenge!.isParticipating, isTrue);

      await community.load();
      expect(community.challenge!.isParticipating, isTrue);
    });

    test('comentar um registo guarda o comentário com o autor', () async {
      final server = FakeServer();
      final auth =
          await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final (_, diary) = await _loaded(server, auth);
      final entry = diary.entryById('1')!;

      await diary.addComment(entry, '  Muito bem explicado!  ');

      final comment = diary.entryById('1')!.comments.last;
      expect(comment.authorName, 'Diogo Martins');
      expect(comment.authorPhotoUrl, '/uploads/fotos/diogomartins.jpg');
      expect(comment.text, 'Muito bem explicado!');
    });
  });

  group('Recuperar a palavra-passe (API)', () {
    test('muda a palavra-passe e desbloqueia a conta', () async {
      final server = FakeServer();
      final auth = _newAuth(server);
      for (var attempt = 0;
          attempt < AuthController.maxLoginAttempts;
          attempt++) {
        await expectLater(
            auth.login(_email, 'errada'), throwsA(isA<AppException>()));
      }

      await auth.resetPassword(_email, 'novapass123');

      await auth.login(_email, 'novapass123');
      expect(auth.currentUser?.id, 3);
    });

    test('avisa quando o email não existe', () async {
      final auth = _newAuth(FakeServer());

      await expectLater(auth.resetPassword('ninguem@iade.pt', 'novapass123'),
          throwsA(isA<AppException>()));
    });
  });

  group('Projetos novos', () {
    test('com sessão, o diário mostra só os registos dos meus projetos',
        () async {
      final server = FakeServer();
      final auth = await _loggedIn(server,
          email: 'diogomartins@myday.pt', password: 'myday123');
      final (projects, diary) = await _loaded(server);
      projects.setUser(auth.currentUser);

      // O Diogo ainda não tem projetos: os registos dos outros não aparecem no diário.
      expect(diary.entries, isEmpty);
      expect(diary.projectNames, isEmpty);
      expect(
          diary.canEdit(diary.entriesForProject('Cálculo I').first), isFalse);

      final project = await projects.createProject(
        name: 'Física I',
        description: '',
        visibility: EntryVisibility.private,
      );
      expect(project.ownerId, 8);
      expect(diary.projectNames, ['Física I']);

      final entry = await diary.addEntry(
        title: 'Movimento uniforme',
        text: 'x = x0 + v·t',
        project: project.name,
        visibility: EntryVisibility.private,
        tags: const [],
      );
      expect(diary.entries.map((e) => e.id), [entry.id]);
      expect(diary.canEdit(entry), isTrue);
    });

    test('apagar a conta remove-a da base de dados e termina a sessão',
        () async {
      final server = FakeServer();
      final auth =
          await _loggedIn(server, email: _diogo, password: _diogoPassword);

      await auth.deleteAccount();

      expect(auth.currentUser, isNull);
      expect(server.utilizadores.any((u) => u['id'] == 8), isFalse);
    });

    test('projetos com a mesma capa passam a ter imagens diferentes', () async {
      final server = FakeServer();
      final (projects, _) = await _loaded(server, await _loggedIn(server));
      await projects.createProject(
        name: 'BD - parte 1',
        description: '',
        visibility: EntryVisibility.private,
        coverImage: AppImages.databases,
      );
      await projects.createProject(
        name: 'BD - parte 2',
        description: '',
        visibility: EntryVisibility.private,
        coverImage: AppImages.databases,
      );

      await projects.load();
      final covers = [
        for (final project in projects.myProjects)
          if (project.name.startsWith('BD - parte')) project.coverImage,
      ];
      expect(covers.length, 2);
      expect(covers.toSet().length, 2,
          reason: 'as duas capas têm de ser diferentes');
      // E a capa sugerida para um projeto novo ainda não é usada por nenhum.
      expect(
          projects.usedCovers,
          isNot(contains(
              AppImages.coverNotIn(Subject.databases, projects.usedCovers))));
    });

    test('a capa escolhida fica guardada e volta da API', () async {
      final (projects, _) = await _loaded(FakeServer());

      await projects.createProject(
        name: 'Projeto com capa',
        description: '',
        visibility: EntryVisibility.private,
        coverImage: AppImages.derivatives,
      );
      await projects.load();

      final project =
          projects.allProjects.firstWhere((p) => p.name == 'Projeto com capa');
      expect(project.coverImage, AppImages.derivatives);
    });

    test('mudar a capa de um projeto para uma imagem ou uma foto', () async {
      final server = FakeServer();
      final (projects, _) = await _loaded(server, await _loggedIn(server));
      final project = await projects.createProject(
        name: 'Projeto para a capa',
        description: '',
        visibility: EntryVisibility.private,
      );

      await projects.changeCover(
          project, const PhotoChoice.asset(AppImages.classroom));
      expect(
          projects.allProjects.firstWhere((p) => p.id == project.id).coverImage,
          AppImages.classroom);

      await projects.changeCover(
          project, PhotoChoice.device(Uint8List.fromList([1, 2, 3]), 'jpg'));
      final cover =
          projects.allProjects.firstWhere((p) => p.id == project.id).coverImage;
      expect(cover, startsWith('/uploads/capas/'));
    });

    test('mudar e tirar a foto de perfil', () async {
      final server = FakeServer();
      final auth = await _loggedIn(server);

      await auth.changePhoto(
          PhotoChoice.device(Uint8List.fromList([1, 2, 3]), 'png'));
      expect(auth.currentUser!.photoUrl, startsWith('/uploads/perfis/'));

      await auth.removePhoto();
      expect(auth.currentUser!.photoUrl, isNull);
    });

    test('criar um projeto e adicionar-lhe registos', () async {
      final (projects, diary) = await _loaded(FakeServer());

      final project = await projects.createProject(
        name: 'Física I',
        description: 'Cinemática e dinâmica.',
        visibility: EntryVisibility.private,
        discipline: projects.disciplines.first,
      );
      expect(project.id, isNotNull);
      expect(project.disciplineName, 'Matemática');
      expect(diary.projectNames, contains('Física I'));
      expect(diary.lastActivityFor('Física I'), 'sem registos');

      await diary.addEntry(
        title: 'Movimento uniforme',
        text: 'x = x0 + v·t',
        project: project.name,
        visibility: EntryVisibility.private,
        tags: const [],
      );
      expect(diary.entriesForProject('Física I').length, 1);
      expect(diary.lastActivityFor('Física I'), 'hoje');
    });

    test('o áudio gravado fica guardado na API e volta ao carregar', () async {
      final server = FakeServer();
      final (projects, diary) = await _loaded(server, await _loggedIn(server));
      final project = await projects.createProject(
        name: 'Projeto com áudio',
        description: '',
        visibility: EntryVisibility.private,
      );

      final entry = await diary.addEntry(
        title: 'Explicação gravada',
        text: 'Resumo da aula.',
        project: project.name,
        visibility: EntryVisibility.private,
        tags: const [],
        audio: MediaFile(
            type: AttachmentType.audio,
            bytes: Uint8List.fromList([1, 2, 3]),
            extension: 'm4a'),
      );
      expect(entry.audioPath, startsWith('/uploads/notas/${entry.id}/audio'));
      expect(entry.videoPath, isNull);

      await diary.load();
      final reloaded = diary
          .entriesForProject(project.name)
          .firstWhere((e) => e.id == entry.id);
      expect(reloaded.mediaLabel, 'Áudio');
    });

    test(
        'editar um registo muda o projeto, as tags, o local, o vídeo e o áudio',
        () async {
      final server = FakeServer();
      final (projects, diary) = await _loaded(server, await _loggedIn(server));
      final first = await projects.createProject(
          name: 'Projeto A',
          description: '',
          visibility: EntryVisibility.private);
      final second = await projects.createProject(
          name: 'Projeto B',
          description: '',
          visibility: EntryVisibility.private);
      final entry = await diary.addEntry(
        title: 'Registo',
        text: 'Texto',
        project: first.name,
        visibility: EntryVisibility.private,
        tags: const ['antiga'],
        location: 'IADE, Lisboa',
        latitude: 38.7,
        longitude: -9.15,
        video: MediaFile(
            type: AttachmentType.video,
            bytes: Uint8List.fromList([1]),
            extension: 'mp4'),
        audio: MediaFile(
            type: AttachmentType.audio,
            bytes: Uint8List.fromList([2]),
            extension: 'm4a'),
      );
      // Um registo pode ter vídeo e áudio ao mesmo tempo.
      expect(entry.videoPath, isNotNull);
      expect(entry.audioPath, isNotNull);
      expect(entry.mediaLabel, 'Vídeo e áudio');

      final edited = await diary.updateEntry(
        entry,
        title: 'Registo',
        text: 'Texto',
        project: second.name,
        visibility: EntryVisibility.private,
        tags: const ['nova', 'sql'],
        removeVideo: true,
      );
      expect(edited.project, 'Projeto B');
      expect(edited.tags, ['nova', 'sql']);
      expect(edited.location, isNull);
      expect(edited.hasCoordinates, isFalse);
      expect(edited.videoPath, isNull);
      expect(edited.audioPath, isNotNull);
      expect(diary.entriesForProject('Projeto B').map((e) => e.id),
          contains(entry.id));
    });

    test('editar um registo troca a fotografia', () async {
      final server = FakeServer();
      final (projects, diary) = await _loaded(server, await _loggedIn(server));
      final project = await projects.createProject(
        name: 'Projeto para editar',
        description: '',
        visibility: EntryVisibility.private,
      );
      final entry = await diary.addEntry(
        title: 'Registo',
        text: 'Texto',
        project: project.name,
        visibility: EntryVisibility.private,
        tags: const [],
        photos: const [PhotoChoice.asset(AppImages.databases)],
      );

      final edited = await diary.updateEntry(
        entry,
        title: 'Registo',
        text: 'Texto',
        project: project.name,
        visibility: EntryVisibility.private,
        tags: const [],
        // Tira a foto que estava e junta outra.
        removedPhotoIds: [entry.photos.first.id],
        photos: const [PhotoChoice.asset(AppImages.derivatives)],
      );
      expect(edited.photos.length, 1);
      expect(edited.imagePath, AppImages.derivatives);
    });

    test('um registo pode ter várias fotografias (no máximo 5)', () async {
      final server = FakeServer();
      final (projects, diary) = await _loaded(server, await _loggedIn(server));
      final project = await projects.createProject(
        name: 'Projeto com várias fotos',
        description: '',
        visibility: EntryVisibility.private,
      );

      final entry = await diary.addEntry(
        title: 'Aula prática',
        text: '',
        project: project.name,
        visibility: EntryVisibility.private,
        tags: const [],
        photos: [
          const PhotoChoice.asset(AppImages.databases),
          const PhotoChoice.asset(AppImages.derivatives),
          PhotoChoice.device(Uint8List.fromList([1, 2, 3]), 'jpg'),
        ],
      );
      expect(entry.photos.length, 3);
      // A primeira foto é a que aparece no diário e no mapa.
      expect(entry.imagePath, AppImages.databases);

      // Já tem 3: com mais 3 passava das 5, e a API recusa a sexta.
      await expectLater(
        diary.updateEntry(
          entry,
          title: 'Aula prática',
          text: '',
          project: project.name,
          visibility: EntryVisibility.private,
          tags: const [],
          photos: const [
            PhotoChoice.asset(AppImages.databases),
            PhotoChoice.asset(AppImages.databases),
            PhotoChoice.asset(AppImages.databases),
          ],
        ),
        throwsA(isA<AppException>()),
      );
    });

    test('a fotografia do registo fica guardada na API', () async {
      final server = FakeServer();
      final (projects, diary) = await _loaded(server, await _loggedIn(server));
      final project = await projects.createProject(
        name: 'Projeto com fotos',
        description: '',
        visibility: EntryVisibility.private,
      );

      final fromApp = await diary.addEntry(
        title: 'Com imagem da app',
        text: '',
        project: project.name,
        visibility: EntryVisibility.private,
        tags: const [],
        photos: const [PhotoChoice.asset(AppImages.databases)],
      );
      expect(fromApp.imagePath, AppImages.databases);

      final fromPhone = await diary.addEntry(
        title: 'Com foto do telemóvel',
        text: '',
        project: project.name,
        visibility: EntryVisibility.private,
        tags: const [],
        photos: [
          PhotoChoice.device(Uint8List.fromList([1, 2, 3]), 'jpg')
        ],
      );
      expect(fromPhone.imagePath,
          startsWith('/uploads/notas/${fromPhone.id}/foto'));

      // Ao voltar a carregar, a foto vem da API.
      await diary.load();
      final reloaded = diary
          .entriesForProject(project.name)
          .firstWhere((e) => e.id == fromPhone.id);
      expect(reloaded.imagePath, fromPhone.imagePath);
    });

    test('não aceita nomes vazios nem repetidos', () async {
      final (projects, _) = await _loaded(FakeServer());
      Future<Project> create(String name) => projects.createProject(
            name: name,
            description: '',
            visibility: EntryVisibility.private,
          );

      await expectLater(create('   '), throwsA(isA<AppException>()));
      await expectLater(create('calculo i'), throwsA(isA<AppException>()));
    });
  });

  group('Pesquisa', () {
    test('encontra registos, projetos e grupos sem ligar a acentos', () async {
      final server = FakeServer();
      final auth = await _loggedIn(server);
      final (projects, diary) = await _loaded(server, auth);

      expect(diary.search('derivadas'), isNotEmpty);
      expect(projects.searchProjects('calculo').map((p) => p.name),
          contains('Cálculo I'));
      expect(projects.searchGroups('quimica'), isNotEmpty);
      expect(diary.search('   '), isEmpty);
    });

    test('encontra pessoas pelo nome ou pela instituição, sem a própria conta',
        () async {
      final server = FakeServer();
      final auth =
          await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final messages = MessageController(server.api, auth);
      await messages.load();

      expect(messages.searchContacts('ines').map((user) => user.name),
          contains('Inês Fonseca'));
      expect(messages.searchContacts('diogo'), isEmpty);
    });
  });

  group('Notificações', () {
    test(
        'mostra mensagens por ler e o desafio da semana, e deixa marcar tudo como lido',
        () async {
      final server = FakeServer();
      final auth =
          await _loggedIn(server, email: _diogo, password: _diogoPassword);
      final (projects, diary) = await _loaded(server, auth);
      final messages = MessageController(server.api, auth);
      final community = CommunityController(server.api);
      await Future.wait([messages.load(), community.load()]);
      final settings = SettingsController();
      final notifications = NotificationController(
          community, auth, diary, messages, projects, settings);

      final types = notifications.notifications.map((n) => n.type);
      expect(types, contains(NotificationType.message));
      expect(types, contains(NotificationType.challenge));
      expect(types, contains(NotificationType.groupReminder));
      expect(notifications.unreadCount, greaterThan(0));

      notifications.markAllAsRead();
      expect(notifications.unreadCount, 0);

      // Com os lembretes desligados no Perfil, os lembretes dos grupos saem.
      settings.setReminders(false);
      final withoutReminders = notifications.notifications.map((n) => n.type);
      expect(withoutReminders, isNot(contains(NotificationType.groupReminder)));
      expect(withoutReminders, isNot(contains(NotificationType.streak)));
      expect(withoutReminders, contains(NotificationType.message));
    });
  });

  group('Exportar em PDF', () {
    test('o nome do ficheiro fica sem acentos nem espaços', () {
      expect(PdfExport.fileName('Normalização: 1FN e 2FN'),
          'normalizacao_1fn_e_2fn');
      expect(PdfExport.fileName('???'), 'registo');
    });

    test('cria o PDF do diário com os registos', () async {
      final server = FakeServer();
      final auth = await _loggedIn(server);
      final (_, diary) = await _loaded(server, auth);

      final bytes = await PdfExport.diary(auth.currentUser!, diary.entries);

      // Todos os PDF começam por "%PDF".
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });
  });

  group('Código QR do perfil', () {
    test('o código tem o id da conta e só os códigos do MyDay são aceites', () {
      expect(ProfileLink.forUser(8), 'myday://perfil/8');
      expect(ProfileLink.userIdFrom('myday://perfil/8'), 8);
      expect(ProfileLink.userIdFrom('https://www.iade.pt'), isNull);
      expect(ProfileLink.userIdFrom('myday://perfil/abc'), isNull);
      expect(ProfileLink.userIdFrom(null), isNull);
    });

    test('ler o código abre o perfil e deixa seguir a pessoa', () async {
      final server = FakeServer();
      await _loggedIn(server);
      final community = CommunityController(server.api);

      final diogo = await community.loadPerson(8);
      expect(diogo.name, 'Diogo Martins');
      expect(diogo.iFollow, isFalse);

      final followed = await community.changeFollowing(diogo, true);
      expect(followed.iFollow, isTrue);
      final unfollowed = await community.changeFollowing(followed, false);
      expect(unfollowed.iFollow, isFalse);
    });
  });

  group('Tradução', () {
    tearDown(() => AppStrings.language = AppLanguage.pt);

    test('em português os textos ficam iguais', () {
      expect(tr('Guardar'), 'Guardar');
      expect(tr('Agora segues {}.', ['Ana']), 'Agora segues Ana.');
    });

    test('em inglês os textos, os números e as datas são traduzidos', () {
      AppStrings.language = AppLanguage.en;
      expect(tr('Guardar'), 'Save');
      expect(tr('3 registos'), '3 entries');
      expect(tr('Agora segues {}.', ['Ana']), 'You now follow Ana.');
      // Um texto que não está no dicionário (o título de um registo) fica como está.
      expect(tr('Modelo ER'), 'Modelo ER');
      expect(DateFormatter.dayOfMonth(DateTime(2026, 12, 4)), '4 December');
    });
  });

  group('DateFormatter', () {
    test(
        'mostra a hora se foi hoje, "Ontem" se foi ontem e a data nos outros dias',
        () {
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1, 20, 30);
      expect(DateFormatter.isToday(now), isTrue);
      expect(DateFormatter.isYesterday(yesterday), isTrue);
      expect(DateFormatter.when(DateTime(now.year, now.month, now.day, 9, 5)),
          '09:05');
      expect(DateFormatter.when(yesterday), 'Ontem');
      expect(DateFormatter.when(DateTime(2025, 1, 5, 10)),
          DateFormatter.shortDate(DateTime(2025, 1, 5)));
    });
  });

  group('SettingsController', () {
    test('as definições ficam guardadas quando a app fecha', () async {
      SharedPreferences.setMockInitialValues({});
      final settings = SettingsController();
      settings.setMicrophone(true);
      settings.setReminders(false);
      settings.setLanguage(AppLanguage.en);
      await Future<void>.delayed(Duration.zero);

      // "Abrir a app outra vez": um controlador novo lê o que ficou guardado.
      final reopened = SettingsController();
      await reopened.load();
      expect(reopened.microphoneEnabled, isTrue);
      expect(reopened.remindersEnabled, isFalse);
      expect(reopened.locationEnabled, isTrue);
      expect(reopened.language, AppLanguage.en);
      settings.setLanguage(AppLanguage.pt);
    });
  });

  group('ProjectController', () {
    test('filtra os projetos pela visibilidade', () async {
      final (projects, _) = await _loaded(FakeServer());

      projects.setFilter(EntryVisibility.public);

      expect(projects.projects, isNotEmpty);
      expect(
          projects.projects
              .every((p) => p.visibility == EntryVisibility.public),
          isTrue);
    });
  });
}
