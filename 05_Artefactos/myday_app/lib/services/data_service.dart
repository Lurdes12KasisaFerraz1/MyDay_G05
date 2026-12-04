import '../models/enums.dart';
import '../models/message.dart';
import '../models/post.dart';
import '../models/study_group.dart';
import '../models/user.dart';
import '../utils/app_images.dart';

/// Dados de exemplo em memória para as partes da app que ainda não usam a
/// API: contas, grupos, comunidade e mensagens. As notas e os projetos já vêm
/// da base de dados, através de MyDayApi.
class DataService {
  DataService() {
    _loadSampleData();
  }

  final List<User> _users = [];
  final List<StudyGroup> _groups = [];
  final List<Post> _posts = [];
  final List<Message> _messages = [];

  List<User> get users => List.unmodifiable(_users);
  List<StudyGroup> get groups => List.unmodifiable(_groups);
  List<Post> get posts => List.unmodifiable(_posts);
  List<Message> get messages => List.unmodifiable(_messages);

  String get weeklyChallenge => 'Explica um conceito em 60 segundos de vídeo';

  User? findUserByEmail(String email) {
    final normalized = email.trim().toLowerCase();
    for (final user in _users) {
      if (user.email == normalized) return user;
    }
    return null;
  }

  bool emailExists(String email) {
    return _users.any((user) => user.email == email.trim().toLowerCase());
  }

  void addUser(User user) => _users.add(user);

  void addMessage(Message message) => _messages.add(message);

  String nextMessageId() => 'm${_messages.length + 1}';

  void _loadSampleData() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    _users.addAll([
      User(
        name: 'Rodrigo Rodrigues',
        email: 'rodrigo@iade.pt',
        password: 'myday2026',
        phone: '912345678',
        course: 'Eng. Informática · IADE',
        avatarPath: AppImages.avatarRodrigo,
        entriesCount: 86,
        followers: 41,
        following: 38,
      ),
      User(
        name: 'Ana Lopes',
        email: 'ana.lopes@iade.pt',
        password: 'myday2026',
        phone: '913456789',
        course: 'Eng. Informática · IADE',
        avatarPath: AppImages.avatarAna,
        entriesCount: 86,
        followers: 41,
        following: 38,
      ),
      User(
        name: 'Admin MyDay',
        email: 'admin@iade.pt',
        password: 'admin2026',
        phone: '910000000',
        course: 'Administração · IADE',
        avatarPath: AppImages.logoIcon,
        role: UserRole.admin,
      ),
      User(
        name: 'Inês Martins',
        email: 'ines.martins@iade.pt',
        password: 'myday2026',
        phone: '914222333',
        course: 'Design · IADE',
        avatarPath: AppImages.avatarInes,
      ),
      User(
        name: 'Tiago Fonseca',
        email: 'tiago.fonseca@iade.pt',
        password: 'myday2026',
        phone: '915444555',
        course: 'Eng. Informática · IADE',
        avatarPath: AppImages.avatarTiago,
      ),
    ]);
    _messages.addAll(_sampleMessages(now));

    _groups.addAll(_sampleGroups(today));

    _posts.addAll([
      Post(
        authorName: 'Inês Martins',
        authorAvatar: AppImages.avatarInes,
        project: 'Química – laboratório',
        timeAgo: '2 h',
        title: 'Titulação ácido-base',
        text: 'Registei a mudança de cor no ponto de equivalência.',
        imagePath: AppImages.chemistryLab,
        visibility: EntryVisibility.friends,
        commentsCount: 4,
        feed: CommunityFeed.following,
      ),
      Post(
        authorName: 'Tiago Reis',
        authorAvatar: AppImages.avatarTiago,
        project: 'Algoritmos',
        timeAgo: '5 h',
        title: 'Grafos: Dijkstra à mão',
        text: 'Fiz o exemplo das aulas passo a passo no caderno.',
        imagePath: AppImages.classroom,
        visibility: EntryVisibility.public,
        commentsCount: 7,
        feed: CommunityFeed.discover,
      ),
      Post(
        authorName: 'Grupo BD 2026',
        authorAvatar: AppImages.avatarTiago,
        project: 'Bases de Dados',
        timeAgo: 'ontem',
        title: 'Resumo para o teste',
        text: 'Juntámos os exercícios de normalização num só documento.',
        imagePath: AppImages.databases,
        visibility: EntryVisibility.friends,
        commentsCount: 2,
        feed: CommunityFeed.groups,
      ),
    ]);
  }

  List<Message> _sampleMessages(DateTime now) {
    final rodrigo = _users[0];
    final ana = _users[1];
    final ines = _users[3];
    final tiago = _users[4];

    Message message(String id, User from, User to, String text, Duration ago, {bool read = true}) {
      final sentAt = now.subtract(ago);
      return Message(
        id: id,
        sender: from,
        receiver: to,
        text: text,
        sentAt: sentAt,
        readAt: read ? sentAt.add(const Duration(minutes: 2)) : null,
      );
    }

    return [
      message('m1', ana, rodrigo, 'Olá! Já fizeste a ficha de derivadas?', const Duration(hours: 3)),
      message('m2', rodrigo, ana, 'Já! Usei a regra da cadeia em quase todas.', const Duration(hours: 2, minutes: 50)),
      message('m3', ana, rodrigo, 'Podes partilhar o teu registo comigo?', const Duration(minutes: 40), read: false),
      message('m4', tiago, rodrigo, 'Vamos rever SQL amanhã na biblioteca?', const Duration(days: 1, hours: 2)),
      message('m5', rodrigo, tiago, 'Combinado, às 10h.', const Duration(days: 1, hours: 1)),
      message('m6', ines, ana, 'Gostei muito do teu projeto de química!', const Duration(hours: 5)),
    ];
  }

  List<StudyGroup> _sampleGroups(DateTime today) {
    final rodrigo = _users[0];
    final ana = _users[1];
    final ines = _users[3];
    final tiago = _users[4];

    GroupMember member(User user, GroupRole role, int daysAgo) {
      return GroupMember(user: user, role: role, joinedAt: today.subtract(Duration(days: daysAgo)));
    }

    return [
      StudyGroup(
        id: 'g1',
        name: 'Grupo BD 2026',
        description: 'Preparação para o teste de Bases de Dados: modelação ER, normalização e SQL.',
        createdAt: today.subtract(const Duration(days: 30)),
        members: [
          member(tiago, GroupRole.owner, 30),
          member(ines, GroupRole.member, 28),
          member(rodrigo, GroupRole.member, 25),
          member(ana, GroupRole.member, 20),
        ],
        sharedEntries: 12,
        reminder: GroupReminder(title: 'Revisão de SQL', schedule: 'Quintas · 18:00'),
      ),
      StudyGroup(
        id: 'g2',
        name: 'Cálculo – exame',
        description: 'Resolver fichas de derivadas e integrais antes do exame de Cálculo I.',
        createdAt: today.subtract(const Duration(days: 14)),
        members: [
          member(ana, GroupRole.owner, 14),
          member(ines, GroupRole.member, 10),
        ],
        sharedEntries: 5,
        reminder: GroupReminder(title: 'Fichas de derivadas', schedule: 'Segundas · 17:30'),
      ),
      StudyGroup(
        id: 'g3',
        name: 'Química – laboratório',
        description: 'Partilha de relatórios e observações das aulas práticas de Química.',
        createdAt: today.subtract(const Duration(days: 7)),
        members: [
          member(ines, GroupRole.owner, 7),
          member(tiago, GroupRole.member, 5),
        ],
        sharedEntries: 3,
      ),
    ];
  }
}
