import 'package:flutter_test/flutter_test.dart';
import 'package:myday_app/controllers/admin_controller.dart';
import 'package:myday_app/controllers/auth_controller.dart';
import 'package:myday_app/controllers/diary_controller.dart';
import 'package:myday_app/controllers/message_controller.dart';
import 'package:myday_app/controllers/notification_controller.dart';
import 'package:myday_app/controllers/project_controller.dart';
import 'package:myday_app/models/app_notification.dart';
import 'package:myday_app/models/challenge.dart';
import 'package:myday_app/models/enums.dart';
import 'package:myday_app/models/project.dart';
import 'package:myday_app/services/data_service.dart';
import 'package:myday_app/services/location_service.dart';
import 'package:myday_app/services/verification_service.dart';
import 'package:myday_app/utils/app_exception.dart';
import 'package:myday_app/utils/app_images.dart';
import 'package:myday_app/utils/validators.dart';

import 'fake_api.dart';

const _email = 'rodrigo@iade.pt';
const _password = 'myday2026';

AuthController _newAuth(FakeServer server, [DataService? dataService]) =>
    AuthController(dataService ?? DataService(), VerificationService(), server.api);

/// Login completo: palavra-passe confirmada pela "API" e depois o código.
Future<AuthController> _loggedIn(
  FakeServer server, {
  DataService? dataService,
  String email = _email,
  String password = _password,
}) async {
  final auth = _newAuth(server, dataService);
  await auth.startLogin(email, password);
  await auth.confirmCode(auth.pendingVerification!.demoCode);
  return auth;
}

/// Controladores ligados ao servidor falso, já com os dados carregados.
Future<(ProjectController, DiaryController)> _loaded(FakeServer server, [DataService? dataService]) async {
  final api = server.api;
  final projects = ProjectController(dataService ?? DataService(), api);
  final diary = DiaryController(api, LocationService(), projects);
  await projects.load();
  await diary.load();
  return (projects, diary);
}

void main() {
  group('Validators', () {
    test('rejeita email sem domínio completo', () {
      expect(Validators.email('ana.lopes@iade'), isNotNull);
      expect(Validators.email('ana.lopes@iade.pt'), isNull);
    });

    test('valida telemóvel e código', () {
      expect(Validators.phone('912 345 678'), isNull);
      expect(Validators.phone('12345'), isNotNull);
      expect(Validators.verificationCode('123456'), isNull);
      expect(Validators.verificationCode('12a456'), isNotNull);
    });
  });

  group('Login com 2 fatores (API)', () {
    test('só inicia sessão depois do código e guarda o token', () async {
      final server = FakeServer();
      final auth = _newAuth(server);

      await auth.startLogin(_email, _password);
      expect(auth.currentUser, isNull);
      expect(server.api.token, isNull);

      await auth.confirmCode(auth.pendingVerification!.demoCode);
      expect(auth.currentUser?.firstName, 'Rodrigo');
      expect(auth.currentUser?.id, 3);
      expect(server.api.token, 'token-3');

      await server.api.fetchProjects();
      expect(server.lastAuthorization, 'Bearer token-3');
    });

    test('entra com uma conta que só existe na base de dados', () async {
      final auth = await _loggedIn(FakeServer(), email: 'diogomartins@myday.pt', password: 'myday123');

      expect(auth.currentUser?.name, 'Diogo Martins');
      expect(auth.currentUser?.course, 'Engenharia Informática · IADE');
      expect(auth.currentUser?.isAdmin, isFalse);
    });

    test('a API bloqueia a conta à 3.ª palavra-passe errada', () async {
      final server = FakeServer();
      final auth = _newAuth(server);

      for (var attempt = 1; attempt <= 3; attempt++) {
        await expectLater(
          auth.startLogin(_email, 'errada'),
          throwsA(isA<AppException>().having((e) => e.title, 'title', 'Não foi possível entrar')),
        );
      }
      // Mesmo com a palavra-passe certa continua bloqueada.
      await expectLater(auth.startLogin(_email, _password), throwsA(isA<AppException>()));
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

  group('Convidado e administrador', () {
    test('o convidado entra sem conta e sem código', () {
      final auth = _newAuth(FakeServer());

      auth.continueAsGuest();

      expect(auth.isGuest, isTrue);
      expect(auth.pendingVerification, isNull);
    });

    test('o administrador vê os totais e desbloqueia uma conta bloqueada', () async {
      final server = FakeServer();
      final student = _newAuth(server);
      for (var attempt = 0; attempt < AuthController.maxLoginAttempts; attempt++) {
        await expectLater(student.startLogin(_email, 'errada'), throwsA(isA<AppException>()));
      }

      final auth = await _loggedIn(server, email: 'admin@iade.pt', password: 'admin2026');
      final admin = AdminController(server.api, auth);
      await admin.load();

      expect(admin.status, LoadStatus.success);
      expect(admin.summary?.users, 3);
      expect(admin.users.any((user) => user.isAdmin), isFalse, reason: 'a própria conta não aparece');
      final rodrigo = admin.lockedUsers.single;
      expect(rodrigo.email, _email);

      await admin.unlockUser(rodrigo);
      expect(admin.lockedUsers, isEmpty);
      await student.startLogin(_email, _password);
      expect(student.pendingVerification?.purpose, VerificationPurpose.login);
    });

    test('o administrador cria desafios; um estudante não', () async {
      final server = FakeServer();
      final auth = await _loggedIn(server, email: 'admin@iade.pt', password: 'admin2026');
      final admin = AdminController(server.api, auth);
      await admin.load();
      expect(admin.challenges.first.status, ChallengeStatus.active);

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
        notAdmin.createChallenge(title: 'x', description: '', start: DateTime(2027), end: DateTime(2027)),
        throwsA(isA<AppException>()),
      );
    });
  });

  group('Registo', () {
    test('a conta só é criada na base de dados depois de confirmar o código', () async {
      final server = FakeServer();
      final auth = _newAuth(server);

      auth.startRegistration(
        name: 'Marta Silva',
        email: 'marta@iade.pt',
        phone: '914 000 111',
        password: 'segredo123',
        course: 'Design · IADE',
        channel: VerificationChannel.sms,
      );
      expect(server.utilizadores.any((u) => u['email'] == 'marta@iade.pt'), isFalse);

      await expectLater(auth.confirmCode('000000'), throwsA(isA<AppException>()));
      await auth.confirmCode(auth.pendingVerification!.demoCode);

      final marta = server.utilizadores.firstWhere((u) => u['email'] == 'marta@iade.pt');
      expect(marta['curso'], 'Design');
      expect(marta['instituicao'], 'IADE');
      expect(auth.currentUser?.firstName, 'Marta');
      expect(server.api.token, isNotNull);
    });

    test('não cria contas com um email que já existe', () async {
      final auth = _newAuth(FakeServer());

      auth.startRegistration(
        name: 'Outro Rodrigo',
        email: _email,
        phone: '912 345 678',
        password: 'segredo123',
        course: 'Design · IADE',
        channel: VerificationChannel.email,
      );

      await expectLater(
        auth.confirmCode(auth.pendingVerification!.demoCode),
        throwsA(isA<AppException>().having((e) => e.message, 'message', 'Já existe uma conta com este email.')),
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
      expect(entry.imagePath, AppImages.databases);
      expect(diary.entryById(entry.id), isNotNull);

      final edited = await diary.updateEntry(
        entry,
        title: 'Joins no WHERE',
        text: 'FROM a, b WHERE a.id = b.a_id',
        visibility: EntryVisibility.public,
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
    test('12 dias com registos dão 12 dias seguidos e a próxima recompensa é aos 14', () async {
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

  group('Mensagens', () {
    Future<MessageController> loggedInAs(String email, String password) async {
      final dataService = DataService();
      final auth = await _loggedIn(FakeServer(), dataService: dataService, email: email, password: password);
      return MessageController(dataService, auth);
    }

    test('mostra as conversas do utilizador, a mais recente primeiro', () async {
      final messages = await loggedInAs(_email, _password);

      final conversations = messages.conversations;

      expect(conversations.first.contact.firstName, 'Ana');
      expect(conversations.first.unread, 1);
      expect(messages.unreadCount, 1);
    });

    test('abrir a conversa marca as mensagens como lidas', () async {
      final messages = await loggedInAs(_email, _password);
      final ana = messages.conversations.first.contact;

      messages.markAsRead(ana);

      expect(messages.unreadCount, 0);
    });

    test('enviar uma mensagem acrescenta-a à conversa', () async {
      final messages = await loggedInAs(_email, _password);
      final ana = messages.conversations.first.contact;
      final before = messages.messagesWith(ana).length;

      messages.send(ana, '  Claro, já partilhei!  ');

      final conversation = messages.messagesWith(ana);
      expect(conversation.length, before + 1);
      expect(conversation.last.text, 'Claro, já partilhei!');
    });

    test('não envia mensagens vazias', () async {
      final messages = await loggedInAs(_email, _password);
      final ana = messages.conversations.first.contact;
      final before = messages.messagesWith(ana).length;

      messages.send(ana, '   ');

      expect(messages.messagesWith(ana).length, before);
    });
  });

  group('Grupos de estudo', () {
    test('entrar e sair de um grupo', () {
      final dataService = DataService();
      final projects = ProjectController(dataService, FakeServer().api);
      final rodrigo = dataService.findUserByEmail(_email)!;
      final quimica = projects.groups.firstWhere((group) => group.id == 'g3');

      projects.joinGroup(quimica, rodrigo);
      expect(quimica.hasMember(rodrigo), isTrue);

      projects.leaveGroup(quimica, rodrigo);
      expect(quimica.hasMember(rodrigo), isFalse);
    });

    test('o dono não pode sair do grupo', () {
      final projects = ProjectController(DataService(), FakeServer().api);
      final group = projects.groups.first;

      expect(() => projects.leaveGroup(group, group.owner), throwsA(isA<AppException>()));
    });
  });

  group('Projetos novos', () {
    test('com sessão, o diário mostra só os registos dos meus projetos', () async {
      final server = FakeServer();
      final auth = await _loggedIn(server, email: 'diogomartins@myday.pt', password: 'myday123');
      final (projects, diary) = await _loaded(server);
      projects.setUser(auth.currentUser);

      // O Diogo ainda não tem projetos: os registos dos outros não aparecem no diário.
      expect(diary.entries, isEmpty);
      expect(diary.projectNames, isEmpty);
      expect(diary.canEdit(diary.entriesForProject('Cálculo I').first), isFalse);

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
    test('encontra registos e projetos sem ligar a acentos', () async {
      final (projects, diary) = await _loaded(FakeServer());

      expect(diary.search('derivadas'), isNotEmpty);
      expect(projects.searchProjects('calculo').map((p) => p.name), contains('Cálculo I'));
      expect(projects.searchGroups('quimica'), isNotEmpty);
      expect(diary.search('   '), isEmpty);
    });
  });

  group('Notificações', () {
    test('mostra mensagens por ler e deixa marcar todas como lidas', () async {
      final dataService = DataService();
      final server = FakeServer();
      final auth = await _loggedIn(server, dataService: dataService);
      final (projects, diary) = await _loaded(server, dataService);
      final notifications = NotificationController(
        dataService,
        auth,
        diary,
        MessageController(dataService, auth),
        projects,
      );

      final types = notifications.notifications.map((n) => n.type);
      expect(types, contains(NotificationType.message));
      expect(types, contains(NotificationType.challenge));
      expect(notifications.unreadCount, greaterThan(0));

      notifications.markAllAsRead();
      expect(notifications.unreadCount, 0);
    });
  });

  group('ProjectController', () {
    test('filtra os projetos pela visibilidade', () async {
      final (projects, _) = await _loaded(FakeServer());

      projects.setFilter(EntryVisibility.public);

      expect(projects.projects, isNotEmpty);
      expect(projects.projects.every((p) => p.visibility == EntryVisibility.public), isTrue);
    });
  });
}
