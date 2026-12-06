import 'package:flutter/foundation.dart';

import '../data/myday_api.dart';
import '../models/challenge.dart';
import '../models/enums.dart';
import '../models/post.dart';
import '../utils/app_exception.dart';

/// Comunidade: o feed (A seguir, Descobrir, Grupos), a pesquisa, os
/// favoritos e o desafio da semana. Tudo vem da API.
class CommunityController extends ChangeNotifier {
  CommunityController(this._api);

  final MyDayApi _api;

  CommunityFeed _feed = CommunityFeed.following;
  String _search = '';
  List<Post> _posts = [];
  Challenge? _challenge;
  LoadStatus _status = LoadStatus.idle;
  String? _errorMessage;

  /// Para ignorar respostas antigas quando se muda de separador ou de pesquisa.
  int _request = 0;

  CommunityFeed get feed => _feed;
  String get searchText => _search;
  List<Post> get posts => List.unmodifiable(_posts);
  LoadStatus get status => _status;
  String? get errorMessage => _errorMessage;

  /// Desafio da semana (do ecrã de Administração). Null se não houver.
  Challenge? get challenge => _challenge;

  Future<void> load() async {
    final request = ++_request;
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _api.fetchCommunity(_feed, search: _search),
        _api.fetchCurrentChallenge(),
      ]);
      if (request != _request) return;
      _posts = results[0] as List<Post>;
      _challenge = results[1] as Challenge?;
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

  /// Inscreve no desafio da semana (tabela utilizador_desafio).
  Future<void> joinChallenge() async {
    final challenge = _challenge;
    if (challenge == null) return;
    await _api.joinChallenge(challenge.id);
  }

  /// Ao sair da conta, o feed volta ao início.
  void reset() {
    _request++;
    _feed = CommunityFeed.following;
    _search = '';
    _posts = [];
    _status = LoadStatus.idle;
    notifyListeners();
  }
}
