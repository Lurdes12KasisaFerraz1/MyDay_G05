import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/community_controller.dart';
import '../models/people_list.dart';
import '../models/user.dart';
import '../utils/app_colors.dart';
import '../utils/app_exception.dart';
import '../utils/app_routes.dart';
import '../utils/messages.dart';
import '../utils/translations.dart';
import '../widgets/app_background.dart';
import '../widgets/app_text.dart';
import '../widgets/community_widgets.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/search_field.dart';
import '../widgets/status_views.dart';

/// Lista de pessoas com o botão Seguir / A seguir: os meus seguidores, quem
/// eu sigo, ou todas as pessoas do MyDay, de todos os cursos e instituições.
/// Tocar numa pessoa abre o perfil dela.
class PeopleScreen extends StatefulWidget {
  const PeopleScreen({
    super.key,
    required this.list,
    required this.communityController,
    required this.authController,
  });

  final PeopleList list;
  final CommunityController communityController;
  final AuthController authController;

  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> {
  List<User>? _people;
  String? _error;
  String _query = '';

  /// Pessoas a quem mudei o "seguir" neste ecrã (para o contador do Perfil).
  bool _changedFollowing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    // Os números do Perfil (Seguidores e A seguir) passam a contar as mudanças.
    if (_changedFollowing) widget.authController.refreshProfile();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final people = await widget.communityController.loadPeople();
      if (mounted) setState(() => _people = people);
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _toggleFollow(User person) async {
    final follow = !person.iFollow;
    try {
      await widget.communityController.changeFollowing(person, follow);
      _changedFollowing = true;
      if (!mounted) return;
      setState(() => person.iFollow = follow);
      final text = follow ? 'Agora segues {}.' : 'Deixaste de seguir {}.';
      showMessage(context, tr(text, [person.firstName]));
    } on AppException catch (error) {
      if (mounted) await showErrorAlert(context, error);
    }
  }

  void _openPerson(User person) {
    final id = person.id;
    if (id != null) {
      Navigator.pushNamed(context, AppRoutes.person, arguments: id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final people = _people;
    final shown = people == null
        ? <User>[]
        : widget.communityController.filterPeople(
            people,
            widget.list,
            query: _query,
            me: widget.authController.currentUser,
          );

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  children: [
                    RoundIconButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: 'Voltar',
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: AppText(widget.list.title,
                          style: Theme.of(context).textTheme.headlineSmall),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: SearchField(
                  hint: 'Nome, curso ou instituição',
                  onChanged: (text) => setState(() => _query = text.trim()),
                ),
              ),
              Expanded(
                child: _error != null
                    ? ErrorView(message: _error!, onRetry: _load)
                    : people == null
                        ? const LoadingView()
                        : shown.isEmpty
                            ? Center(
                                child: AppText(
                                  widget.list.emptyText,
                                  style: const TextStyle(
                                      color: AppColors.textMuted),
                                ),
                              )
                            : ListView.builder(
                                padding:
                                    const EdgeInsets.fromLTRB(12, 4, 12, 24),
                                itemCount: shown.length,
                                itemBuilder: (context, index) {
                                  final person = shown[index];
                                  return PersonFollowTile(
                                    person: person,
                                    onTap: () => _openPerson(person),
                                    onToggleFollow: () => _toggleFollow(person),
                                  );
                                },
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
