import 'package:flutter/material.dart';

import '../controllers/community_controller.dart';
import '../controllers/load_status.dart';
import '../controllers/message_controller.dart';
import '../models/people_list.dart';
import '../models/post.dart';
import '../models/study_group.dart';
import '../models/user.dart';
import '../utils/app_colors.dart';
import '../utils/app_exception.dart';
import '../utils/app_routes.dart';
import '../utils/messages.dart';
import '../utils/translations.dart';
import '../widgets/app_text.dart';
import '../widgets/choice_tabs.dart';
import '../widgets/community_widgets.dart';
import '../widgets/guest_banner.dart';
import '../widgets/post_card.dart';
import '../widgets/project_card.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/screen_title.dart';
import '../widgets/search_field.dart';
import '../widgets/status_views.dart';

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({
    super.key,
    required this.communityController,
    required this.onBack,
    required this.onParticipate,
    required this.messageController,
    required this.onOpenMessages,
    required this.requireAccount,
    required this.onCreateGroup,
    this.isGuest = false,
    this.onCreateAccount,
    this.currentUser,
  });

  /// Quem tem a sessão (para o "Criado por ti" nos grupos).
  final User? currentUser;

  /// Pede ao convidado para criar conta antes de [action]. Devolve true se já tem conta.
  final Future<bool> Function(String action) requireAccount;

  /// O convidado vê este separador como "Explorar", com a faixa do modo convidado.
  final bool isGuest;
  final VoidCallback? onCreateAccount;

  final CommunityController communityController;
  final VoidCallback onBack;
  final VoidCallback onParticipate;
  final MessageController messageController;
  final VoidCallback onOpenMessages;

  /// Abre a folha para criar um grupo novo.
  final VoidCallback onCreateGroup;

  Future<void> _toggleFavorite(BuildContext context, Post post) async {
    if (!await requireAccount('favoritar publicações')) return;
    try {
      await communityController.toggleFavorite(post);
    } on AppException catch (error) {
      if (context.mounted) await showErrorAlert(context, error);
    }
  }

  Future<void> _follow(BuildContext context, User person) async {
    try {
      await communityController.follow(person);
      if (context.mounted) {
        showMessage(context, tr('Agora segues {}.', [person.firstName]));
      }
    } on AppException catch (error) {
      if (context.mounted) await showErrorAlert(context, error);
    }
  }

  /// Abre o perfil de uma pessoa (com Seguir e Enviar mensagem).
  void _openPerson(BuildContext context, User person) {
    final id = person.id;
    if (id != null) {
      Navigator.pushNamed(context, AppRoutes.person, arguments: id);
    }
  }

  /// Abre a publicação no ecrã do registo, onde se veem e escrevem comentários.
  void _openPost(BuildContext context, Post post) {
    Navigator.pushNamed(context, AppRoutes.entryDetail,
        arguments: post.toEntry());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: communityController,
      builder: (context, _) {
        final posts = communityController.posts;
        final challenge = communityController.challenge;
        final status = communityController.status;

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Row(
              children: [
                Expanded(
                    child: ScreenTitle(isGuest ? 'Explorar' : 'Comunidade')),
                // O ponto azul aparece quando há mensagens por ler.
                if (!isGuest)
                  ListenableBuilder(
                    listenable: messageController,
                    builder: (context, _) => RoundIconButton(
                      icon: Icons.chat_bubble_outline_rounded,
                      tooltip: 'Mensagens',
                      showBadge: messageController.unreadCount > 0,
                      onPressed: onOpenMessages,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (isGuest) ...[
              GuestBanner(onCreateAccount: onCreateAccount),
              const SizedBox(height: 14),
            ],
            SearchField(
                hint: 'Pessoas, projetos, tags…',
                onChanged: communityController.search),
            const SizedBox(height: 14),
            ChoiceTabs<CommunityFeed>(
              options: CommunityFeed.values,
              selected: communityController.feed,
              labelOf: (feed) => feed.label,
              onSelected: communityController.setFeed,
            ),
            const SizedBox(height: 16),
            if (communityController.feed == CommunityFeed.groups)
              ..._groupsSection(context)
            else ...[
              if (challenge != null) ...[
                ChallengeBanner(
                  title: challenge.title,
                  label: challenge.isMonthly
                      ? 'Desafio do mês'
                      : 'Desafio da semana',
                  isParticipating: challenge.isParticipating,
                  onParticipate: onParticipate,
                ),
                const SizedBox(height: 14),
              ],
              if (communityController.feed == CommunityFeed.discover &&
                  communityController.followersToFollowBack.isNotEmpty) ...[
                FollowersSection(
                  people: communityController.followersToFollowBack,
                  onFollow: (person) => _follow(context, person),
                ),
                const SizedBox(height: 18),
              ],
              if (communityController.feed == CommunityFeed.discover &&
                  !isGuest) ...[
                PeopleToDiscoverSection(
                  people: [
                    for (final person in communityController.peopleToDiscover)
                      if (currentUser == null ||
                          !person.isSamePerson(currentUser!))
                        person,
                  ],
                  onOpenPerson: (person) => _openPerson(context, person),
                  onFollow: (person) => _follow(context, person),
                  onSeeAll: () => Navigator.pushNamed(context, AppRoutes.people,
                      arguments: PeopleList.everyone),
                ),
                const SizedBox(height: 18),
              ],
              ..._postsSection(context, posts, status),
            ],
          ],
        );
      },
    );
  }

  List<Widget> _groupsSection(BuildContext context) {
    final status = communityController.status;
    final groups = communityController.groups;
    if (isGuest) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: AppText('Cria conta para entrares em grupos de estudo.',
              style: TextStyle(color: AppColors.textMuted)),
        ),
      ];
    }
    if (status == LoadStatus.loading && groups.isEmpty) {
      return const [LoadingView(message: 'A carregar os teus grupos…')];
    }
    if (status == LoadStatus.error && groups.isEmpty) {
      return [
        ErrorView(
          message: communityController.errorMessage ??
              'Não foi possível carregar os grupos.',
          onRetry: communityController.load,
        ),
      ];
    }
    final newGroupButton = OutlinedButton.icon(
      onPressed: onCreateGroup,
      icon: const Icon(Icons.add_rounded, size: 20),
      label: const AppText('Novo grupo'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.link,
        side: const BorderSide(color: AppColors.surfaceBorder),
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
    if (groups.isEmpty) {
      return [
        newGroupButton,
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: AppText('Ainda não estás em nenhum grupo.',
              style: TextStyle(color: AppColors.textMuted)),
        ),
      ];
    }
    return [
      newGroupButton,
      const SizedBox(height: 14),
      for (final StudyGroup group in groups) ...[
        StudyGroupCard(
          group: group,
          currentUser: currentUser,
          onTap: () async {
            await Navigator.pushNamed(context, AppRoutes.groupDetail,
                arguments: group);
            // Ao voltar, atualiza os membros (alguém pode ter entrado ou saído).
            communityController.load();
          },
        ),
        const SizedBox(height: 14),
      ],
    ];
  }

  List<Widget> _postsSection(
      BuildContext context, List<Post> posts, LoadStatus status) {
    return [
      if (status == LoadStatus.loading && posts.isEmpty)
        const LoadingView(message: 'A carregar a comunidade…')
      else if (status == LoadStatus.error && posts.isEmpty)
        ErrorView(
          message: communityController.errorMessage ??
              'Não foi possível carregar a comunidade.',
          onRetry: communityController.load,
        )
      else if (posts.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: AppText(
            communityController.feed == CommunityFeed.following && !isGuest
                ? 'Ainda não há publicações de quem segues. Experimenta o separador Descobrir.'
                : 'Não há publicações para mostrar.',
            style: const TextStyle(color: AppColors.textMuted),
          ),
        ),
      for (final post in posts) ...[
        PostCard(
          post: post,
          highlightPublic: isGuest,
          onTap: () => _openPost(context, post),
          onFavorite: () => _toggleFavorite(context, post),
          onComments: () => _openPost(context, post),
        ),
        const SizedBox(height: 14),
      ],
    ];
  }
}
