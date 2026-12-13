import 'package:flutter/material.dart';

import '../models/post.dart';
import '../utils/app_colors.dart';
import '../utils/app_images.dart';
import '../utils/app_theme.dart';
import '../utils/date_formatter.dart';
import 'app_text.dart';
import 'person_avatar.dart';
import 'tags.dart';

/// Publicação de um colega na Comunidade.
class PostCard extends StatelessWidget {
  const PostCard({
    super.key,
    required this.post,
    required this.onFavorite,
    required this.onComments,
    this.onTap,
    this.highlightPublic = false,
  });

  final Post post;

  /// Abre a publicação (o registo, com os comentários).
  final VoidCallback? onTap;
  final VoidCallback onFavorite;
  final VoidCallback onComments;

  /// No Explorar do convidado a etiqueta "Público" fica a azul (mockup 04b).
  final bool highlightPublic;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: AppTheme.card(radius: 22),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                PersonAvatar.user(post.author, radius: 21),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        post.author.name,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white),
                      ),
                      // Como no mockup: "Química · FCUL · 2 h".
                      AppText(
                        '${post.author.course} · ${DateFormatter.timeAgo(post.createdAt)}',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                VisibilityBadge(
                  visibility: post.visibility,
                  showIcon: false,
                  large: true,
                  highlightPublic: highlightPublic,
                ),
              ],
            ),
          ),
          InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(post.title,
                          style: textTheme.titleMedium?.copyWith(fontSize: 17)),
                      const SizedBox(height: 4),
                      AppText(post.text,
                          style: textTheme.bodyMedium?.copyWith(fontSize: 15)),
                    ],
                  ),
                ),
                // Só aparece imagem quando o registo tem fotografias.
                if (post.imagePath != null)
                  Image(
                    image: AppImages.provider(post.imagePath!),
                    height: 170,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: AppImages.fallback,
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: onComments,
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 19),
                  label: AppText('${post.commentsCount}'),
                  style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary),
                ),
                TextButton.icon(
                  onPressed: onFavorite,
                  icon: Icon(
                    post.isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: 19,
                    color: post.isFavorite ? AppColors.favorite : null,
                  ),
                  label: AppText(post.isFavorite ? 'Favorito' : 'Favoritar'),
                  style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
