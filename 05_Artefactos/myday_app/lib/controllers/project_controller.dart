import 'package:flutter/foundation.dart';

import '../data/myday_api.dart';
import '../models/discipline.dart';
import '../models/entry_visibility.dart';
import '../models/photo_choice.dart';
import '../models/project.dart';
import '../models/study_group.dart';
import '../models/user.dart';
import '../utils/app_exception.dart';
import '../utils/app_images.dart';
import '../utils/text_search.dart';
import 'load_status.dart';

class ProjectController extends ChangeNotifier {
  ProjectController(this._api);

  final MyDayApi _api;

  List<Project> _projects = [];
  List<StudyGroup> _groups = [];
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
    if (user == null) _groups = [];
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
    if (user != null && user.isGuest) return false;
    if (user == null || user.id == null) return true;
    return user.isAdmin || project.ownerId == user.id;
  }

  LoadStatus get status => _status;
  String? get errorMessage => _errorMessage;
  EntryVisibility? get filter => _filter;
  List<Discipline> get disciplines => List.unmodifiable(_disciplines);

  /// Todos os grupos de estudo (para pesquisar e entrar).
  List<StudyGroup> get groups => List.unmodifiable(_groups);

  /// Grupos de que o utilizador é membro.
  List<StudyGroup> get myGroups {
    final user = _user;
    if (user == null) return const [];
    return _groups.where((group) => group.hasMember(user)).toList();
  }

  /// Todos os projetos, sem o filtro de visibilidade.
  List<Project> get allProjects => List.unmodifiable(_projects);

  /// Capas usadas pelos meus projetos (para sugerir uma diferente num projeto novo).
  List<String> get usedCovers =>
      [for (final project in myProjects) project.coverImage];

  /// Quando dois projetos têm a mesma capa, um deles passa a mostrar outra
  /// imagem que ainda não esteja a ser usada. O projeto mais recente fica
  /// sempre com a capa que o utilizador escolheu; o mais antigo é que muda.
  List<Project> _withDifferentCovers(List<Project> projects) {
    final newestFirst = [...projects];
    newestFirst
        .sort((first, second) => (second.id ?? 0).compareTo(first.id ?? 0));

    final used = <String>[];
    final coverOfProject = <Project, String>{};
    for (final project in newestFirst) {
      var cover = project.coverImage;
      if (used.contains(cover)) {
        cover = AppImages.coverNotIn(project.subject, used);
      }
      used.add(cover);
      coverOfProject[project] = cover;
    }

    // A lista volta pela ordem original, só com as capas trocadas.
    final result = <Project>[];
    for (final project in projects) {
      final cover = coverOfProject[project] ?? project.coverImage;
      result.add(
          cover == project.coverImage ? project : project.withCover(cover));
    }
    return result;
  }

  /// Projetos do separador Projetos: os do utilizador, com o filtro.
  List<Project> get projects {
    final mine = myProjects;
    if (_filter == null) return mine;
    return mine.where((project) => project.visibility == _filter).toList();
  }

  /// Carrega os projetos e as disciplinas da API.
  Future<void> load() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _projects = _withDifferentCovers(await _api.fetchProjects());
      _disciplines = await _api.fetchDisciplines();
      _status = LoadStatus.success;
    } on AppException catch (error) {
      _errorMessage = error.message;
      _status = LoadStatus.error;
    }
    await _loadGroups();
    notifyListeners();
  }

  /// Os grupos precisam de sessão: o convidado não os vê.
  Future<void> _loadGroups() async {
    final user = _user;
    if (user == null || user.isGuest || user.id == null) {
      _groups = [];
      return;
    }
    try {
      _groups = await _api.fetchGroups();
    } on AppException {
      _groups = [];
    }
  }

  StudyGroup? groupById(int id) {
    for (final group in _groups) {
      if (group.id == id) return group;
    }
    return null;
  }

  void _replaceGroup(StudyGroup updated) {
    _groups = [
      for (final group in _groups) group.id == updated.id ? updated : group
    ];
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
      throw const AppException('Precisas de uma conta para criar projetos.',
          title: 'Sem conta');
    }
    final exists = _projects.any(
      (project) =>
          TextSearch.normalize(project.name) == TextSearch.normalize(cleanName),
    );
    if (exists) {
      throw const AppException('Já tens um projeto com este nome.',
          title: 'Projeto repetido');
    }

    final project = await _api.createProject(
      name: cleanName,
      description: description.trim(),
      visibility: visibility,
      disciplineId: discipline?.id,
      coverImage: coverImage,
    );
    _projects = [project, ..._projects];
    notifyListeners();
    return project;
  }

  /// Edita um projeto meu: nome, descrição, disciplina e visibilidade.
  /// O nome continua obrigatório e não pode repetir o de outro projeto.
  Future<Project> updateProject(
    Project project, {
    required String name,
    required String description,
    required EntryVisibility visibility,
    Discipline? discipline,
  }) async {
    final id = project.id;
    if (id == null || !canEdit(project)) {
      throw const AppException('Só podes editar os teus projetos.',
          title: 'Projeto de outra pessoa');
    }
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const AppException('Dá um nome ao projeto.', title: 'Falta o nome');
    }
    final exists = _projects.any(
      (other) =>
          other.id != id &&
          TextSearch.normalize(other.name) == TextSearch.normalize(cleanName),
    );
    if (exists) {
      throw const AppException('Já tens um projeto com este nome.',
          title: 'Projeto repetido');
    }

    final updated = await _api.updateProject(
      projectId: id,
      name: cleanName,
      description: description.trim(),
      visibility: visibility,
      disciplineId: discipline?.id,
    );
    _projects = [
      for (final current in _projects) current.id == id ? updated : current
    ];
    notifyListeners();
    return updated;
  }

  /// Apaga um projeto meu, com todos os registos dele.
  Future<void> deleteProject(Project project) async {
    final id = project.id;
    if (id == null || !canEdit(project)) {
      throw const AppException('Só podes apagar os teus projetos.',
          title: 'Projeto de outra pessoa');
    }
    await _api.deleteProject(id);
    _projects = [
      for (final current in _projects)
        if (current.id != id) current
    ];
    notifyListeners();
  }

  /// Muda a capa de um projeto meu. A capa nova aparece logo em todos os ecrãs.
  Future<Project> changeCover(Project project, PhotoChoice cover) async {
    final id = project.id;
    if (id == null || !canEdit(project)) {
      throw const AppException('Só podes mudar a capa dos teus projetos.',
          title: 'Projeto de outra pessoa');
    }
    final updated = await _api.changeProjectCover(id, cover);
    _projects = [
      for (final current in _projects) current.id == id ? updated : current,
    ];
    notifyListeners();
    return updated;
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
    return groups
        .where((group) =>
            TextSearch.matches(query, [group.name, group.description]))
        .toList();
  }

  /// Cria um grupo; quem o cria fica como dono e pode juntar outras pessoas.
  Future<StudyGroup> createGroup(
      {required String name, required String description}) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const AppException('Dá um nome ao grupo.', title: 'Falta o nome');
    }
    if (_user?.isGuest ?? false) {
      throw const AppException('Precisas de uma conta para criar grupos.',
          title: 'Sem conta');
    }
    final group = await _api.createGroup(
        name: cleanName, description: description.trim());
    _groups = [group, ..._groups];
    notifyListeners();
    return group;
  }

  /// O utilizador com sessão é o dono do grupo?
  bool isGroupOwner(StudyGroup group) {
    final user = _user;
    return user != null && group.owner.isSamePerson(user);
  }

  /// O dono muda o nome e a descrição do grupo.
  Future<StudyGroup> updateGroup(StudyGroup group,
      {required String name, required String description}) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const AppException('Dá um nome ao grupo.', title: 'Falta o nome');
    }
    if (!isGroupOwner(group)) {
      throw const AppException('Só o dono pode editar o grupo.',
          title: 'Sem permissão');
    }
    final updated = await _api.updateGroup(group.id,
        name: cleanName, description: description.trim());
    _replaceGroup(updated);
    return updated;
  }

  /// O dono apaga o grupo, com a conversa, o lembrete e os membros.
  Future<void> deleteGroup(StudyGroup group) async {
    if (!isGroupOwner(group)) {
      throw const AppException('Só o dono pode apagar o grupo.',
          title: 'Sem permissão');
    }
    await _api.deleteGroup(group.id);
    _groups = [
      for (final current in _groups)
        if (current.id != group.id) current
    ];
    notifyListeners();
  }

  /// Pessoas que ainda não estão no grupo, para o dono escolher quem juntar.
  Future<List<User>> peopleOutside(StudyGroup group) async {
    final people = await _api.fetchPeople();
    return [
      for (final person in people)
        if (!group.hasMember(person)) person
    ];
  }

  Future<StudyGroup> addMember(StudyGroup group, User person) async {
    final updated = await _api.addGroupMember(group.id, person.id!);
    _replaceGroup(updated);
    return updated;
  }

  Future<StudyGroup> removeMember(StudyGroup group, User person) async {
    final updated = await _api.removeGroupMember(group.id, person.id!);
    _replaceGroup(updated);
    return updated;
  }

  Future<StudyGroup> joinGroup(StudyGroup group, User user) async {
    if (user.isGuest) {
      throw const AppException('Precisas de uma conta para entrar num grupo.',
          title: 'Sem conta');
    }
    if (group.hasMember(user)) return group;
    final updated = await _api.joinGroup(group.id);
    _replaceGroup(updated);
    return updated;
  }

  /// O dono não pode sair: o grupo ficaria sem ninguém a geri-lo.
  Future<StudyGroup> leaveGroup(StudyGroup group, User user) async {
    if (group.owner.isSamePerson(user)) {
      throw const AppException(
          'És o dono deste grupo, por isso não podes sair.',
          title: 'Não é possível sair');
    }
    final updated = await _api.leaveGroup(group.id);
    _replaceGroup(updated);
    return updated;
  }

  /// O lembrete é do grupo inteiro, por isso só o dono o liga e desliga.
  /// Cada membro pode deixar de o ver com o interruptor Lembretes do Perfil.
  Future<StudyGroup> toggleReminder(StudyGroup group) async {
    final reminder = group.reminder;
    if (reminder == null) return group;
    if (!isGroupOwner(group)) {
      throw const AppException('Só o dono liga e desliga o lembrete do grupo.',
          title: 'Sem permissão');
    }
    final updated =
        await _api.setGroupReminder(group.id, active: !reminder.isActive);
    _replaceGroup(updated);
    return updated;
  }

  void setFilter(EntryVisibility? visibility) {
    _filter = visibility;
    notifyListeners();
  }
}
