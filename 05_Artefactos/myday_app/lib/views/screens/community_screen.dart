import 'package:flutter/material.dart';

import '../../controllers/community_controller.dart';
import '../../controllers/message_controller.dart';
import '../../models/entry.dart';
import '../../models/enums.dart';
import '../../models/post.dart';
import '../../models/study_group.dart';
import '../../models/user.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_images.dart';
import '../../utils/app_exception.dart';
import '../../utils/app_routes.dart';
import '../../utils/messages.dart';
import '../widgets/choice_tabs.dart';
import '../widgets/person_avatar.dart';
import '../widgets/post_card.dart';
import '../widgets/project_card.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/screen_title.dart';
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
      if (context.mounted) showMessage(context, 'Agora segues ${person.firstName}.');
    } on AppException catch (error) {
      if (context.mounted) await showErrorAlert(context, error);
    }
  }

  /// Abre a publicação no ecrã do registo, onde se veem e escrevem comentários.
  void _openPost(BuildContext context, Post post) {
    final entry = Entry(
      id: '${post.id}',
      title: post.title,
      text: post.text,
      subject: post.subject,
      project: post.project,
      createdAt: post.createdAt,
      visibility: post.visibility,
      imagePath: AppImages.forSubject(post.subject),
      author: post.author,
      isFavorite: post.isFavorite,
      favoritesCount: post.favoritesCount,
      commentsCount: post.commentsCount,
    );
    Navigator.pushNamed(context, AppRoutes.entryDetail, arguments: entry);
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
                Expanded(child: ScreenTitle(isGuest ? 'Explorar' : 'Comunidade')),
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
              _GuestBanner(onCreateAccount: onCreateAccount),
              const SizedBox(height: 14),
            ],
            TextField(
              onChanged: communityController.search,
              style: const TextStyle(fontSize: 16, color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Pessoas, projetos, tags…',
                hintStyle: const TextStyle(fontSize: 16, color: AppColors.textSubtle),
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: Icon(Icons.search_rounded, color: AppColors.textMuted),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
                filled: true,
                fillColor: AppColors.glass,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: const BorderSide(color: AppColors.glassBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: const BorderSide(color: AppColors.glassBorder),
                ),
              ),
            ),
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
                _ChallengeBanner(
                  title: challenge.title,
                  label: challenge.isMonthly ? 'Desafio do mês' : 'Desafio da semana',
                  isParticipating: challenge.isParticipating,
                  onParticipate: onParticipate,
                ),
                const SizedBox(height: 14),
              ],
              if (communityController.feed == CommunityFeed.discover &&
                  communityController.followersToFollowBack.isNotEmpty) ...[
                _FollowersSection(
                  people: communityController.followersToFollowBack,
                  onFollow: (person) => _follow(context, person),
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
          child: Text('Cria conta para entrares em grupos de estudo.', style: TextStyle(color: AppColors.textMuted)),
        ),
      ];
    }
    if (status == LoadStatus.loading && groups.isEmpty) {
      return const [LoadingView(message: 'A carregar os teus grupos…')];
    }
    if (status == LoadStatus.error && groups.isEmpty) {
      return [
        ErrorView(
          message: communityController.errorMessage ?? 'Não foi possível carregar os grupos.',
          onRetry: communityController.load,
        ),
      ];
    }
    if (groups.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Text('Ainda não estás em nenhum grupo.', style: TextStyle(color: AppColors.textMuted)),
        ),
      ];
    }
    return [
      for (final StudyGroup group in groups) ...[
        StudyGroupCard(
          group: group,
          currentUser: currentUser,
          onTap: () => Navigator.pushNamed(context, AppRoutes.groupDetail, arguments: group),
        ),
        const SizedBox(height: 14),
      ],
    ];
  }

  List<Widget> _postsSection(BuildContext context, List<Post> posts, LoadStatus status) {
    return [
      if (status == LoadStatus.loading && posts.isEmpty)
        const LoadingView(message: 'A carregar a comunidade…')
      else if (status == LoadStatus.error && posts.isEmpty)
        ErrorView(
          message: communityController.errorMessage ?? 'Não foi possível carregar a comunidade.',
          onRetry: communityController.load,
        )
      else if (posts.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text(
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

/// "Seguem-te": quem te segue e ainda não segues (mockup 09b).
class _FollowersSection extends StatelessWidget {
  const _FollowersSection({required this.people, required this.onFollow});

  final List<User> people;
  final ValueChanged<User> onFollow;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Seguem-te', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 20)),
        const SizedBox(height: 8),
        for (final person in people)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                PersonAvatar.user(person, radius: 21),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        person.name,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                      const Text(
                        'Segue-te · ainda não a segues',
                        style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => onFollow(person),
                  child: const Text(
                    'Seguir',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.link),
                  ),
                ),
              ],
            ),
          ),
        const Divider(color: AppColors.surfaceBorder, height: 16),
      ],
    );
  }
}

/// Faixa do modo convidado (ecrã 04b do mockup).
class _GuestBanner extends StatelessWidget {
  const _GuestBanner({required this.onCreateAccount});

  final VoidCallback? onCreateAccount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: const Color(0x1FF2B33D),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x59F2B33D)),
      ),
      child: Row(
        children: [
          const Icon(Icons.person_outline_rounded, color: Color(0xFFF2B33D)),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Estás como convidado',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                ),
                SizedBox(height: 2),
                Text('Só vês conteúdo público.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          FilledButton(
            onPressed: onCreateAccount,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            ),
            child: const Text('Criar conta', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _ChallengeBanner extends StatelessWidget {
  const _ChallengeBanner({
    required this.title,
    required this.label,
    required this.isParticipating,
    required this.onParticipate,
  });

  final String title;

  /// "Desafio do mês" ou "Desafio da semana".
  final String label;

  /// Já inscrito: o botão passa a "A participar" (mockup 09).
  final bool isParticipating;
  final VoidCallback onParticipate;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 150,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(AppImages.classroom, fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xF50B0B0E), Color(0xBF0B0B0E), Color(0x260B0B0E)],
                  stops: [0, 0.55, 1],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: 230,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 128,
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.gold,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        label,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF3D2800)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18, height: 1.25, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                    const Spacer(),
                    SizedBox(
                      height: 34,
                      child: FilledButton(
                        onPressed: onParticipate,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0B1F44),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                        child: Text(isParticipating ? 'A participar' : 'Participar'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
