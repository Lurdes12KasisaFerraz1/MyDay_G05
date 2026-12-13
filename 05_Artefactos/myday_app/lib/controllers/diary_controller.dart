import 'package:flutter/foundation.dart';

import '../data/location_service.dart';
import '../data/myday_api.dart';
import '../models/comment.dart';
import '../models/entry.dart';
import '../models/entry_visibility.dart';
import '../models/media_file.dart';
import '../models/photo_choice.dart';
import '../models/project.dart';
import '../models/streak_reward.dart';
import '../utils/app_exception.dart';
import '../utils/date_formatter.dart';
import '../utils/text_search.dart';
import 'load_status.dart';
import 'project_controller.dart';

/// Registos do diário (tabela nota). As notas vêm da API: criar, ver,
/// editar e apagar passam todos pelo servidor.
class DiaryController extends ChangeNotifier {
  DiaryController(this._api, this._locationService, this._projectController);

  final MyDayApi _api;
  final LocationService _locationService;

  /// Os projetos (e o seu prj_id) são geridos pelo controlador de projetos.
  final ProjectController _projectController;

  List<Entry> _entries = [];
  LoadStatus _status = LoadStatus.idle;
  String? _errorMessage;

  /// Número máximo de fotografias por registo (o mesmo limite da API).
  static const int maxPhotos = 5;

  static const List<StreakReward> rewards = [
    StreakReward(days: 3, title: 'Arranque', description: '3 dias seguidos'),
    StreakReward(days: 7, title: 'Uma semana', description: '7 dias seguidos'),
    StreakReward(
        days: 14, title: 'Duas semanas', description: '14 dias seguidos'),
    StreakReward(
        days: 30, title: 'Mês de ouro', description: '30 dias seguidos'),
    StreakReward(days: 60, title: 'Imparável', description: '60 dias seguidos'),
    StreakReward(
        days: 100, title: 'Lenda do MyDay', description: '100 dias seguidos'),
  ];

  /// O diário mostra só os registos dos projetos do utilizador com sessão
  /// iniciada. As notas de outros continuam acessíveis pelos projetos deles.
  List<Entry> get entries {
    final userId = _projectController.currentUser?.id;
    if (userId == null) return List.unmodifiable(_entries);
    final mine = {
      for (final project in _projectController.myProjects) project.id
    };
    return List.unmodifiable(
        _entries.where((entry) => mine.contains(entry.projectId)));
  }

  /// Registos agrupados por dia, do mais recente para o mais antigo (Diário).
  List<List<Entry>> get entriesByDay {
    final sorted = [...entries]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final days = <List<Entry>>[];
    for (final entry in sorted) {
      if (days.isNotEmpty &&
          DateFormatter.isSameDay(days.last.first.createdAt, entry.createdAt)) {
        days.last.add(entry);
      } else {
        days.add([entry]);
      }
    }
    return days;
  }

  LoadStatus get status => _status;
  String? get errorMessage => _errorMessage;

  /// Carrega as notas da API. Os ecrãs mostram "a carregar", "erro" ou a lista
  /// conforme o [status].
  Future<void> load() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final loaded = await _api.fetchEntries();
      // Mantém o que só existe na app (favorito, foto escolhida) nas notas que já estavam carregadas.
      _entries = [
        for (final entry in loaded)
          if (entryById(entry.id) case final previous?)
            entry.withLocalDataFrom(previous)
          else
            entry,
      ];
      _status = LoadStatus.success;
    } on AppException catch (error) {
      _errorMessage = error.message;
      _status = LoadStatus.error;
    }
    notifyListeners();
    _namePlacesSavedAsCoordinates();
  }

  /// Registos antigos guardaram as coordenadas como nome do local
  /// ("38.78204, -9.10151"). Procura o nome do sítio e guarda-o na API.
  Future<void> _namePlacesSavedAsCoordinates() async {
    final coordinates = RegExp(r'^-?\d+\.\d+, -?\d+\.\d+$');
    for (final entry in _entries) {
      final location = entry.location;
      if (location == null ||
          !coordinates.hasMatch(location) ||
          !entry.hasCoordinates ||
          !canEdit(entry)) {
        continue;
      }

      final name =
          await _locationService.placeName(entry.latitude!, entry.longitude!);
      if (name == null) continue;
      try {
        final updated = await _api.updateEntry(
          entry.id,
          projectId: entry.projectId,
          title: entry.title,
          text: entry.text,
          visibility: entry.visibility,
          tags: entry.tags,
          location: name,
          latitude: entry.latitude,
          longitude: entry.longitude,
        );
        _entries = [
          for (final current in _entries)
            current.id == entry.id
                ? updated.withLocalDataFrom(current)
                : current,
        ];
        notifyListeners();
      } on AppException {
        // Sem ligação: fica para a próxima vez que a app carregar os registos.
      }
    }
  }

  Entry? entryById(String id) {
    for (final entry in _entries) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  List<Entry> get entriesWithLocation =>
      entries.where((entry) => entry.hasCoordinates).toList();

  List<Entry> get todayEntries => _entriesOn(DateTime.now());

  List<String> get projectNames {
    return _projectController.myProjects
        .map((project) => project.name)
        .toList();
  }

  /// Registos do mês atual ("3 registos em novembro", no cartão do Diário).
  int get entriesThisMonth {
    final now = DateTime.now();
    return entries
        .where((entry) =>
            entry.createdAt.year == now.year &&
            entry.createdAt.month == now.month)
        .length;
  }

  int get entriesThisWeek {
    final weekStart = _startOfWeek(DateTime.now());
    return entries
        .where((entry) => !entry.createdAt.isBefore(weekStart))
        .length;
  }

  /// Sete valores (segunda a domingo) que indicam os dias com registos.
  List<bool> get weekActivity {
    final weekStart = _startOfWeek(DateTime.now());
    return List.generate(7, (index) {
      final day = weekStart.add(Duration(days: index));
      return entries
          .any((entry) => DateFormatter.isSameDay(entry.createdAt, day));
    });
  }

  /// Cria a nota na base de dados (POST /notas) e envia as fotos, o vídeo e o
  /// áudio escolhidos (POST /notas/:id/ficheiros).
  Future<Entry> addEntry({
    required String title,
    required String text,
    required String project,
    required EntryVisibility visibility,
    required List<String> tags,
    String? location,
    double? latitude,
    double? longitude,
    List<PhotoChoice> photos = const [],
    MediaFile? video,
    MediaFile? audio,
  }) async {
    final projectId = projectNamed(project)?.id;
    if (projectId == null) {
      throw const AppException('Escolhe um dos teus projetos.',
          title: 'Projeto inválido');
    }

    var created = await _api.createEntry(
      projectId: projectId,
      title: title.trim(),
      text: text.trim(),
      visibility: visibility,
      tags: tags,
      location: location,
      latitude: latitude,
      longitude: longitude,
    );
    // As fotografias vão em pedidos à parte, já com o id da nota criada.
    for (final photo in photos) {
      created = await _api.addEntryFile(
        created.id,
        assetPath: photo.assetPath,
        bytes: photo.bytes,
        extension: photo.extension,
      );
    }
    // O vídeo e o áudio também vão em pedidos à parte.
    for (final media in [video, audio]) {
      if (media == null) continue;
      created = await _api.addEntryFile(
        created.id,
        type: media.apiType,
        bytes: media.bytes,
        extension: media.extension,
      );
    }
    final entry = created;
    _entries = [entry, ..._entries];
    notifyListeners();
    return entry;
  }

  /// Edita a nota na base de dados (PUT /notas/:id).
  Future<Entry> updateEntry(
    Entry entry, {
    required String title,
    required String text,
    required String project,
    required EntryVisibility visibility,
    required List<String> tags,
    String? location,
    double? latitude,
    double? longitude,
    List<PhotoChoice> photos = const [],
    List<int> removedPhotoIds = const [],
    MediaFile? video,
    MediaFile? audio,
    bool removeVideo = false,
    bool removeAudio = false,
  }) async {
    var updated = await _api.updateEntry(
      entry.id,
      // O administrador pode editar registos de projetos que não são dele.
      projectId: projectNamed(project)?.id ?? entry.projectId,
      title: title.trim(),
      text: text.trim(),
      visibility: visibility,
      tags: tags,
      location: location,
      latitude: latitude,
      longitude: longitude,
    );
    if (removeVideo) updated = await _api.deleteEntryFile(entry.id, 'video');
    if (removeAudio) updated = await _api.deleteEntryFile(entry.id, 'audio');

    // Primeiro saem as fotos tiradas, depois entram as novas.
    for (final photoId in removedPhotoIds) {
      updated = await _api.deleteEntryPhoto(entry.id, photoId);
    }
    for (final photo in photos) {
      updated = await _api.addEntryFile(
        entry.id,
        assetPath: photo.assetPath,
        bytes: photo.bytes,
        extension: photo.extension,
      );
    }
    // O vídeo e o áudio novos substituem os anteriores na API.
    for (final media in [video, audio]) {
      if (media == null) continue;
      updated = await _api.addEntryFile(
        entry.id,
        type: media.apiType,
        bytes: media.bytes,
        extension: media.extension,
      );
    }
    final merged = updated.withLocalDataFrom(entry);
    _replace(entry.id, merged);
    return merged;
  }

  /// Apaga a nota da base de dados (DELETE /notas/:id).
  Future<void> deleteEntry(Entry entry) async {
    await _api.deleteEntry(entry.id);
    _entries = _entries.where((item) => item.id != entry.id).toList();
    notifyListeners();
  }

  /// Vai buscar os comentários de uma nota (GET /notas/:id).
  Future<void> loadComments(Entry entry) async {
    final detail = await _api.fetchEntry(entry.id);
    // O registo pode não estar no diário (ex.: aberto da Comunidade).
    final current = entryById(entry.id) ?? entry;
    current.comments
      ..clear()
      ..addAll(detail.comments);
    current
      ..commentsCount = detail.comments.length
      ..favoritesCount = detail.favoritesCount
      ..isFavorite = detail.isFavorite;
    notifyListeners();
  }

  /// Coordenadas atuais do GPS, para guardar no registo e mostrar no mapa.
  Future<({double latitude, double longitude})> currentLocation() async {
    final position = await _locationService.currentPosition();
    return (latitude: position.latitude, longitude: position.longitude);
  }

  /// Nome do sítio (rua, cidade) para mostrar em vez das coordenadas.
  Future<String?> placeNameFor(double latitude, double longitude) {
    return _locationService.placeName(latitude, longitude);
  }

  List<Entry> entriesOn(DateTime day) => _entriesOn(day);

  List<Entry> entriesForProject(String projectName) {
    // Todos os registos do projeto, mesmo que não seja do utilizador.
    return _entries.where((entry) => entry.project == projectName).toList();
  }

  /// Texto curto da última atividade de um projeto: "hoje", "ontem", "há 3 dias".
  String lastActivityFor(String projectName) {
    final projectEntries = entriesForProject(projectName);
    if (projectEntries.isEmpty) return 'sem registos';

    final latest = projectEntries
        .map((entry) => _dateOnly(entry.createdAt))
        .reduce((a, b) => a.isAfter(b) ? a : b);
    // Arredonda as horas para não falhar nos dias de mudança de hora (23 ou 25 horas).
    final days =
        (_dateOnly(DateTime.now()).difference(latest).inHours + 12) ~/ 24;
    return switch (days) {
      <= 0 => 'hoje',
      1 => 'ontem',
      // Como no mockup: "há 3 dias" na última semana, depois a data ("16 nov").
      < 7 => 'há $days dias',
      _ => DateFormatter.dayMonth(latest),
    };
  }

  /// Registos cujo título, texto, tags, projeto ou disciplina contêm [query].
  List<Entry> search(String query) {
    return entries
        .where((entry) => TextSearch.matches(query, [
              entry.title,
              entry.text,
              entry.project,
              entry.subject.label,
              ...entry.tags,
            ]))
        .toList();
  }

  Project? projectNamed(String name) => _projectController.projectNamed(name);

  /// Se o utilizador pode editar e apagar este registo (é dono do projeto).
  bool canEdit(Entry entry) {
    final project = projectNamed(entry.project);
    if (project != null) return _projectController.canEdit(project);
    // Registo de um projeto que não está na lista (ex.: aberto da Comunidade).
    final me = _projectController.currentUser;
    if (me != null && me.isGuest) return false;
    if (me == null || me.id == null) return true;
    return me.isAdmin || (entry.author?.isSamePerson(me) ?? false);
  }

  bool canEditProject(Project project) => _projectController.canEdit(project);

  /// Conquista "1.º projeto público".
  bool get hasPublicProject => _projectController.myProjects
      .any((project) => project.visibility == EntryVisibility.public);

  /// Dias (sem horas) em que existe pelo menos um registo.
  Set<DateTime> get activeDays =>
      {for (final entry in entries) _dateOnly(entry.createdAt)};

  /// Dias seguidos com registos até hoje. Se hoje ainda não há registo, a
  /// sequência conta até ontem, para não se perder a meio do dia.
  int get currentStreak {
    final days = activeDays;
    var day = _dateOnly(DateTime.now());
    if (!days.contains(day)) day = _previousDay(day);

    var streak = 0;
    while (days.contains(day)) {
      streak++;
      day = _previousDay(day);
    }
    return streak;
  }

  int get bestStreak {
    final days = activeDays.toList()..sort();
    var best = 0;
    var run = 0;
    DateTime? previous;
    for (final day in days) {
      run = previous != null && _previousDay(day) == previous ? run + 1 : 1;
      if (run > best) best = run;
      previous = day;
    }
    return best;
  }

  /// Próxima recompensa por desbloquear, ou null se já tem todas.
  StreakReward? get nextReward {
    for (final reward in rewards) {
      if (reward.days > currentStreak) return reward;
    }
    return null;
  }

  /// Favorito na base de dados (tabela favorito).
  Future<void> toggleFavorite(Entry entry) async {
    final result = await _api.setFavorite(entry.id, !entry.isFavorite);
    entry
      ..isFavorite = result.isFavorite
      ..favoritesCount = result.count;
    notifyListeners();
  }

  /// Publica o comentário na base de dados e atualiza a lista do registo.
  Future<void> addComment(Entry entry, String text) async {
    final content = text.trim();
    if (content.isEmpty) return;
    if (content.length > 1000) {
      throw const AppException('O comentário tem no máximo 1000 caracteres.',
          title: 'Comentário demasiado longo');
    }
    final comments = await _api.addComment(entry.id, content);
    entry.comments
      ..clear()
      ..addAll(comments);
    entry.commentsCount = comments.length;
    notifyListeners();
  }

  /// Pode apagar o comentário quem o escreveu ou quem pode alterar o registo
  /// (o dono do projeto ou um administrador).
  bool canDeleteComment(Entry entry, Comment comment) {
    final me = _projectController.currentUser;
    if (me == null || me.isGuest || comment.id == null) return false;
    return (me.id != null && comment.authorId == me.id) || canEdit(entry);
  }

  /// Apaga o comentário na base de dados e atualiza a lista do registo.
  Future<void> deleteComment(Entry entry, Comment comment) async {
    final id = comment.id;
    if (id == null) return;
    final comments = await _api.deleteComment(entry.id, id);
    entry.comments
      ..clear()
      ..addAll(comments);
    entry.commentsCount = comments.length;
    notifyListeners();
  }

  void _replace(String id, Entry entry) {
    _entries = [for (final item in _entries) item.id == id ? entry : item];
    notifyListeners();
  }

  List<Entry> _entriesOn(DateTime day) {
    return entries
        .where((entry) => DateFormatter.isSameDay(entry.createdAt, day))
        .toList();
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  // Construído a partir do dia e não com Duration, para não falhar nas
  // mudanças de hora (dias com 23 ou 25 horas).
  DateTime _previousDay(DateTime day) =>
      DateTime(day.year, day.month, day.day - 1);

  DateTime _startOfWeek(DateTime date) {
    final day = _dateOnly(date);
    return day.subtract(Duration(days: day.weekday - 1));
  }
}
