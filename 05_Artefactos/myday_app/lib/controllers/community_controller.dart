import 'package:flutter/foundation.dart';

import '../data/myday_api.dart';
import '../models/challenge.dart';
import '../models/people_list.dart';
import '../models/post.dart';
import '../models/study_group.dart';
import '../models/user.dart';
import '../utils/app_exception.dart';
import '../utils/text_search.dart';
import 'load_status.dart';

/// Comunidade: o feed (A seguir, Descobrir, Grupos), a pesquisa, os
/// favoritos e o desafio. Tudo vem da API.
///
/// Como no mockup: o Descobrir mostra primeiro quem te segue e ainda não
/// segues ("Seguem-te") e o separador Grupos mostra os teus grupos.
class CommunityController extends ChangeNotifier {
  CommunityController(this._api);

  final MyDayApi _api;

  CommunityFeed _feed = CommunityFeed.following;
  String _search = '';
  List<Post> _posts = [];
  List<User> _people = [];
  List<StudyGroup> _groups = [];
  Challenge? _challenge;
  LoadStatus _status = LoadStatus.idle;
  String? _errorMessage;

  /// Para ignorar respostas antigas quando se muda de separador ou de pesquisa.
  int _request = 0;

  CommunityFeed get feed => _feed;
  String get searchText => _search;
  List<Post> get posts => List.unmodifiable(_posts);

  /// Pessoas que te seguem e que ainda não segues (secção "Seguem-te").
  List<User> get followersToFollowBack => [
        for (final person in _people)
          if (person.followsMe && !person.iFollow) person,
      ];

  /// Pessoas que ainda não segues, de todos os cursos e instituições
  /// (secção "Pessoas no MyDay" do Descobrir).
  List<User> get peopleToDiscover => [
        for (final person in _people)
          if (!person.iFollow && !person.followsMe) person,
      ];

  /// Grupos de que fazes parte (separador Grupos).
  List<StudyGroup> get groups => List.unmodifiable(_groups);

  /// O convidado não tem sessão: não vê pessoas nem grupos.
  bool get _hasSession => _api.token != null;
  LoadStatus get status => _status;
  String? get errorMessage => _errorMessage;

  /// Desafio atual (criado no ecrã de Administração). Null se não houver.
  Challenge? get challenge => _challenge;

  Future<void> load() async {
    final request = ++_request;
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final feed = _feed;
      final results = await Future.wait([
        // No separador Grupos aparecem os grupos, não publicações.
        feed == CommunityFeed.groups
            ? Future.value(<Post>[])
            : _api.fetchCommunity(feed, search: _search),
        _api.fetchCurrentChallenge(),
        feed == CommunityFeed.discover && _hasSession
            ? _api.fetchPeople()
            : Future.value(<User>[]),
        feed == CommunityFeed.groups && _hasSession
            ? _api.fetchGroups()
            : Future.value(<StudyGroup>[]),
      ]);
      if (request != _request) return;
      _posts = results[0] as List<Post>;
      _challenge = results[1] as Challenge?;
      _people = results[2] as List<User>;
      _groups = _filterGroups(results[3] as List<StudyGroup>);
      _status = LoadStatus.success;
    } on AppException catch (error) {
      if (request != _request) return;
      _errorMessage = error.message;
      _status = LoadStatus.error;
    }
    notifyListeners();
  }

  Future<void> setFeed(CommunityFeed feed) async {
    if (feed == _feed) return;
    _feed = feed;
    await load();
  }

  Future<void> search(String text) async {
    final value = text.trim();
    if (value == _search) return;
    _search = value;
    await load();
  }

  Future<void> toggleFavorite(Post post) async {
    final result = await _api.setFavorite('${post.id}', !post.isFavorite);
    post
      ..isFavorite = result.isFavorite
      ..favoritesCount = result.count;
    notifyListeners();
  }

  List<StudyGroup> _filterGroups(List<StudyGroup> groups) {
    if (_search.isEmpty) return groups;
    final text = _search.toLowerCase();
    return groups
        .where((group) => group.name.toLowerCase().contains(text))
        .toList();
  }

  /// Inscreve no desafio atual (tabela utilizador_desafio). Quem já
  /// participa ("A participar") não é inscrito outra vez.
  Future<void> joinChallenge() async {
    final challenge = _challenge;
    if (challenge == null || challenge.isParticipating) return;
    await _api.joinChallenge(challenge.id);
    challenge.isParticipating = true;
    notifyListeners();
  }

  /// Segue alguém do Descobrir ("Seguem-te" ou "Pessoas no MyDay").
  Future<void> follow(User person) async {
    await changeFollowing(person, true);
  }

  /// Todas as pessoas do MyDay (de todas as instituições), com "sigo" e
  /// "segue-me". Usado nas listas de seguidores e de quem sigo.
  Future<List<User>> loadPeople() => _api.fetchPeople();

  /// Pessoas de uma lista do ecrã de pessoas (sem o próprio [me]),
  /// filtradas pela pesquisa por nome, curso ou instituição.
  List<User> filterPeople(List<User> everyone, PeopleList list,
      {String query = '', User? me}) {
    return [
      for (final person in everyone)
        if (me == null || !person.isSamePerson(me))
          if (list == PeopleList.everyone ||
              (list == PeopleList.followers && person.followsMe) ||
              (list == PeopleList.following && person.iFollow))
            if (query.trim().isEmpty ||
                TextSearch.matches(query, [person.name, person.course]))
              person,
    ];
  }

  /// Perfil de uma pessoa, por exemplo depois de ler o código QR dela.
  Future<User> loadPerson(int userId) => _api.fetchPerson(userId);

  /// Segue ou deixa de seguir uma pessoa e devolve o perfil atualizado.
  Future<User> changeFollowing(User person, bool follow) async {
    final id = person.id;
    if (id == null) {
      throw const AppException('Esta pessoa não existe na base de dados.');
    }
    final updated = await _api.setFollowing(id, follow);
    // A mesma pessoa na lista do Descobrir passa a mostrar o novo estado.
    for (final other in _people) {
      if (other.isSamePerson(person)) other.iFollow = follow;
    }
    notifyListeners();
    return updated;
  }

  /// Ao sair da conta, o feed volta ao início.
  void reset() {
    _request++;
    _feed = CommunityFeed.following;
    _search = '';
    _posts = [];
    _people = [];
    _groups = [];
    _status = LoadStatus.idle;
    notifyListeners();
  }
}
