import 'package:flutter/material.dart';

import '../../controllers/community_controller.dart';
import '../../controllers/message_controller.dart';
import '../../models/entry.dart';
import '../../models/enums.dart';
import '../../models/post.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_images.dart';
import '../../utils/app_exception.dart';
import '../../utils/app_routes.dart';
import '../../utils/messages.dart';
import '../widgets/choice_tabs.dart';
import '../widgets/post_card.dart';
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
  });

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
                if (!isGuest) ...[
                  RoundIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Voltar ao Diário', onPressed: onBack),
                  const SizedBox(width: 12),
                ],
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
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Pessoas, projetos, tags…',
                hintStyle: const TextStyle(color: AppColors.textSubtle),
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textSubtle),
                filled: true,
                fillColor: AppColors.glass,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.glassBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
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
            if (challenge != null) ...[
              _ChallengeBanner(challenge: challenge.title, onParticipate: onParticipate),
              const SizedBox(height: 14),
            ],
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
                onTap: () => _openPost(context, post),
                onFavorite: () => _toggleFavorite(context, post),
                onComments: () => _openPost(context, post),
              ),
              const SizedBox(height: 14),
            ],
          ],
        );
      },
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
  const _ChallengeBanner({required this.challenge, required this.onParticipate});

  final String challenge;
  final VoidCallback onParticipate;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 148,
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
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.gold,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Desafio da semana',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF3D2800)),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      challenge,
                      style: const TextStyle(fontSize: 17, height: 1.3, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                    const Spacer(),
                    SizedBox(
                      height: 34,
                      child: FilledButton(
                        onPressed: onParticipate,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.background,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                        ),
                        child: const Text('Participar'),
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
