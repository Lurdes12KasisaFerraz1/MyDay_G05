import 'package:flutter/foundation.dart';

import '../data/myday_api.dart';
import '../models/discipline.dart';
import '../models/enums.dart';
import '../models/project.dart';
import '../models/study_group.dart';
import '../models/user.dart';
import '../services/data_service.dart';
import '../utils/app_exception.dart';
import '../utils/text_search.dart';

class ProjectController extends ChangeNotifier {
  ProjectController(this._dataService, this._api);

  /// Os grupos ainda vêm dos dados de exemplo; os projetos vêm da API.
  final DataService _dataService;
  final MyDayApi _api;

  List<Project> _projects = [];
  List<Discipline> _disciplines = [];
  LoadStatus _status = LoadStatus.idle;
  String? _errorMessage;

  /// null significa "Todos".
  EntryVisibility? _filter;

  /// Utilizador com sessão iniciada (definido pela app quando entra ou sai).
  User? _user;

  User? get currentUser => _user;

  void setUser(User? user) {
    if (identical(user, _user)) return;
    _user = user;
    notifyListeners();
  }

  /// Projetos do utilizador: só nestes pode criar registos. Sem sessão da
  /// base de dados (testes, dados de exemplo) são todos.
  List<Project> get myProjects {
    final userId = _user?.id;
    if (userId == null) return allProjects;
    return _projects.where((project) => project.ownerId == userId).toList();
  }

  /// O dono do projeto e os administradores podem alterar os registos.
  bool canEdit(Project project) {
    final user = _user;
    if (user == null || user.id == null) return true;
    return user.isAdmin || project.ownerId == user.id;
  }

  LoadStatus get status => _status;
  String? get errorMessage => _errorMessage;
  EntryVisibility? get filter => _filter;
  List<Discipline> get disciplines => List.unmodifiable(_disciplines);
  List<StudyGroup> get groups => _dataService.groups;

  /// Todos os projetos, sem o filtro de visibilidade.
  List<Project> get allProjects => List.unmodifiable(_projects);

  List<Project> get projects {
    if (_filter == null) return allProjects;
    return _projects.where((project) => project.visibility == _filter).toList();
  }

  /// Carrega os projetos e as disciplinas da API.
  Future<void> load() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _projects = await _api.fetchProjects();
      _disciplines = await _api.fetchDisciplines();
      _status = LoadStatus.success;
    } on AppException catch (error) {
      _errorMessage = error.message;
      _status = LoadStatus.error;
    }
    notifyListeners();
  }

  Project? projectNamed(String name) {
    for (final project in _projects) {
      if (project.name == name) return project;
    }
    return null;
  }

  /// Cria um projeto na base de dados. O nome é obrigatório, tem no máximo 40
  /// caracteres (prj_name) e não pode repetir o de outro projeto.
  Future<Project> createProject({
    required String name,
    required String description,
    required EntryVisibility visibility,
    Discipline? discipline,
    String? coverImage,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const AppException('Dá um nome ao projeto.', title: 'Falta o nome');
    }
    if (_user?.isGuest ?? false) {
      throw const AppException('Precisas de uma conta para criar projetos.', title: 'Sem conta');
    }
    final exists = _projects.any(
      (project) => TextSearch.normalize(project.name) == TextSearch.normalize(cleanName),
    );
    if (exists) {
      throw const AppException('Já tens um projeto com este nome.', title: 'Projeto repetido');
    }

    final created = await _api.createProject(
      name: cleanName,
      description: description.trim(),
      visibility: visibility,
      disciplineId: discipline?.id,
    );
    // A capa escolhida ainda não vai para o servidor: fica só na app.
    final project = coverImage == null
        ? created
        : Project(
            id: created.id,
            ownerId: created.ownerId,
            name: created.name,
            coverImage: coverImage,
            visibility: created.visibility,
            subject: created.subject,
            disciplineName: created.disciplineName,
            description: created.description,
          );
    _projects = [project, ..._projects];
    notifyListeners();
    return project;
  }

  List<Project> searchProjects(String query) {
    return _projects
        .where((project) => TextSearch.matches(query, [
              project.name,
              project.description,
              project.subject.label,
              project.disciplineName ?? '',
            ]))
        .toList();
  }

  List<StudyGroup> searchGroups(String query) {
    return groups.where((group) => TextSearch.matches(query, [group.name, group.description])).toList();
  }

  void joinGroup(StudyGroup group, User user) {
    if (user.isGuest) {
      throw const AppException('Precisas de uma conta para entrar num grupo.', title: 'Sem conta');
    }
    if (group.hasMember(user)) return;
    group.members.add(GroupMember(user: user, role: GroupRole.member, joinedAt: DateTime.now()));
    notifyListeners();
  }

  /// O dono não pode sair: o grupo ficaria sem ninguém a geri-lo.
  void leaveGroup(StudyGroup group, User user) {
    if (group.owner == user) {
      throw const AppException('És o dono deste grupo, por isso não podes sair.', title: 'Não é possível sair');
    }
    group.members.removeWhere((member) => member.user == user);
    notifyListeners();
  }

  void toggleReminder(StudyGroup group) {
    final reminder = group.reminder;
    if (reminder == null) return;
    reminder.isActive = !reminder.isActive;
    notifyListeners();
  }

  void setFilter(EntryVisibility? visibility) {
    _filter = visibility;
    notifyListeners();
  }
}
