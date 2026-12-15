import 'package:flutter/material.dart';

import '../models/comment.dart';
import '../models/entry.dart';
import '../utils/app_colors.dart';
import '../utils/app_images.dart';
import '../utils/date_formatter.dart';
import '../utils/translations.dart';
import 'app_text.dart';
import 'person_avatar.dart';
import 'round_icon_button.dart';
import 'tags.dart';

/// Partes do ecrã Detalhe do registo: imagem, informação, local, ações e comentários.
///
/// As fotografias do registo, a passar para o lado (ou com as setas), com "1/3" no canto.
/// A foto aparece inteira, sem cortes; tocar nela abre-a em ecrã inteiro, com zoom.
class EntryHeroImage extends StatefulWidget {
  const EntryHeroImage({
    super.key,
    required this.images,
    required this.isDeleting,
    required this.canEdit,
    required this.onEdit,
    required this.onDelete,
  });

  final List<String> images;
  final bool isDeleting;

  /// Só o dono do projeto (ou um administrador) vê editar e apagar.
  final bool canEdit;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<EntryHeroImage> createState() => _EntryHeroImageState();
}

class _EntryHeroImageState extends State<EntryHeroImage> {
  final _pageController = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  /// Mostra a foto em ecrã inteiro, no tamanho original, com zoom de dois dedos.
  void _openFullScreen(String image) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                maxScale: 5,
                child: Image(
                  image: AppImages.provider(image),
                  fit: BoxFit.contain,
                  errorBuilder: AppImages.fallback,
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: RoundIconButton(
                  icon: Icons.close_rounded,
                  tooltip: 'Fechar',
                  onPressed: () => Navigator.pop(dialogContext),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _goToPage(int page) {
    _pageController.animateToPage(page,
        duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    final isDeleting = widget.isDeleting;
    final canEdit = widget.canEdit;
    final onEdit = widget.onEdit;
    final onDelete = widget.onDelete;

    return SizedBox(
      height: 290,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (images.isEmpty)
            const ColoredBox(color: AppColors.surface)
          else
            PageView.builder(
              controller: _pageController,
              itemCount: images.length,
              onPageChanged: (page) => setState(() => _page = page),
              itemBuilder: (context, index) {
                final image = AppImages.provider(images[index]);
                // A foto inteira (contain), sem cortar nem perder qualidade,
                // sobre um fundo escuro.
                return GestureDetector(
                  onTap: () => _openFullScreen(images[index]),
                  child: ColoredBox(
                    color: Colors.black,
                    child: Image(
                      image: image,
                      fit: BoxFit.contain,
                      errorBuilder: AppImages.fallback,
                    ),
                  ),
                );
              },
            ),
          // O gradiente fica por cima das fotos sem impedir de as passar.
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x590B0B0E),
                    Colors.transparent,
                    Colors.transparent,
                    AppColors.background
                  ],
                  stops: [0, 0.22, 0.88, 1],
                ),
              ),
            ),
          ),
          // Setas para mudar de foto (úteis no Chrome, onde não há dedo para arrastar).
          if (_page > 0)
            Positioned(
              left: 12,
              top: 0,
              bottom: 0,
              child: Center(
                child: _PhotoArrow(
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'Foto anterior',
                  onPressed: () => _goToPage(_page - 1),
                ),
              ),
            ),
          if (_page < images.length - 1)
            Positioned(
              right: 12,
              top: 0,
              bottom: 0,
              child: Center(
                child: _PhotoArrow(
                  icon: Icons.chevron_right_rounded,
                  tooltip: 'Foto seguinte',
                  onPressed: () => _goToPage(_page + 1),
                ),
              ),
            ),
          if (images.length > 1)
            Positioned(
              right: 20,
              bottom: 24,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: const Color(0x99000000),
                    borderRadius: BorderRadius.circular(12)),
                child: AppText(
                  '${_page + 1}/${images.length}',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white),
                ),
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Align(
                alignment: Alignment.topCenter,
                child: Row(
                  children: [
                    RoundIconButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: 'Voltar',
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Spacer(),
                    if (canEdit) ...[
                      RoundIconButton(
                          icon: Icons.edit_outlined,
                          tooltip: 'Editar registo',
                          onPressed: onEdit),
                      const SizedBox(width: 8),
                    ],
                    if (!canEdit)
                      const SizedBox.shrink()
                    else if (isDeleting)
                      const SizedBox.square(
                        dimension: 44,
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    else
                      RoundIconButton(
                          icon: Icons.delete_outline_rounded,
                          tooltip: 'Apagar registo',
                          onPressed: onDelete),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Botão redondo e escuro, por cima da foto, para passar à foto anterior ou seguinte.
class _PhotoArrow extends StatelessWidget {
  const _PhotoArrow(
      {required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0x99000000),
      shape: const CircleBorder(),
      child: IconButton(
        icon: Icon(icon, color: Colors.white),
        tooltip: tr(tooltip),
        onPressed: onPressed,
      ),
    );
  }
}

class EntryInfo extends StatelessWidget {
  const EntryInfo(
      {super.key,
      required this.entry,
      required this.onProjectTap,
      required this.onMapTap});

  final Entry entry;
  final VoidCallback onProjectTap;
  final VoidCallback onMapTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SubjectChip(subject: entry.subject),
            const SizedBox(width: 8),
            ActionChip(
              label: AppText(entry.project),
              onPressed: onProjectTap,
              backgroundColor: AppColors.glass,
              side: BorderSide.none,
              labelStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary),
              visualDensity: VisualDensity.compact,
            ),
            const Spacer(),
            VisibilityBadge(visibility: entry.visibility),
          ],
        ),
        const SizedBox(height: 10),
        AppText(entry.title,
            style: textTheme.headlineMedium?.copyWith(fontSize: 26)),
        const SizedBox(height: 4),
        AppText(DateFormatter.shortDateTime(entry.createdAt),
            style: textTheme.bodySmall),
        if (entry.text.isNotEmpty) ...[
          const SizedBox(height: 12),
          AppText(entry.text, style: textTheme.bodyLarge),
        ],
        if (entry.location != null) ...[
          const SizedBox(height: 14),
          EntryLocationRow(location: entry.location!, onMapTap: onMapTap),
        ],
        if (entry.tags.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final tag in entry.tags)
                AppText('#$tag',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.link)),
            ],
          ),
        ],
      ],
    );
  }
}

/// O vídeo ou o áudio do registo. "Abrir" mostra-o no leitor do telemóvel.
class EntryMediaRow extends StatelessWidget {
  const EntryMediaRow({super.key, required this.isVideo, required this.onOpen});

  final bool isVideo;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
          color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Icon(isVideo ? Icons.videocam_outlined : Icons.mic_none_rounded,
              size: 20, color: AppColors.gold),
          const SizedBox(width: 10),
          Expanded(
            child: AppText(
              isVideo ? 'Vídeo' : 'Áudio',
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white),
            ),
          ),
          TextButton(
            onPressed: onOpen,
            child: AppText(isVideo ? 'Ver vídeo' : 'Ouvir',
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: AppColors.link)),
          ),
        ],
      ),
    );
  }
}

class EntryLocationRow extends StatelessWidget {
  const EntryLocationRow(
      {super.key, required this.location, required this.onMapTap});

  final String location;
  final VoidCallback onMapTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
          color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          const Icon(Icons.place_outlined, size: 20, color: AppColors.link),
          const SizedBox(width: 10),
          Expanded(
            child: AppText(
              location,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white),
            ),
          ),
          TextButton(
            onPressed: onMapTap,
            child: const AppText('Ver no mapa',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: AppColors.link)),
          ),
        ],
      ),
    );
  }
}

class EntryActionsBar extends StatelessWidget {
  const EntryActionsBar(
      {super.key,
      required this.entry,
      required this.onFavorite,
      required this.onExport});

  final Entry entry;
  final VoidCallback onFavorite;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border.symmetric(
            horizontal: BorderSide(color: AppColors.surfaceBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextButton.icon(
              onPressed: onFavorite,
              icon: Icon(
                entry.isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: entry.isFavorite
                    ? AppColors.favorite
                    : AppColors.textSecondary,
              ),
              label: AppText(entry.isFavorite ? 'Favorito' : 'Favoritar'),
              style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: TextButton.icon(
              onPressed: null,
              icon: const Icon(Icons.chat_bubble_outline_rounded),
              label: AppText(
                  '${entry.comments.isEmpty ? entry.commentsCount : entry.comments.length}'),
              style: TextButton.styleFrom(
                  disabledForegroundColor: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: TextButton.icon(
              onPressed: onExport,
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const AppText('PDF'),
              style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class CommentTile extends StatelessWidget {
  const CommentTile({super.key, required this.comment, this.onDelete});

  final Comment comment;

  /// Só aparece para quem escreveu o comentário ou para o dono do registo.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PersonAvatar(
            name: comment.authorName,
            photoUrl: comment.authorPhotoUrl,
            assetPath: comment.authorAvatar,
            radius: 18,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.only(
                  topRight: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                  topLeft: Radius.circular(4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    '${comment.authorName} · ${DateFormatter.timeAgo(comment.createdAt)}',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                  const SizedBox(height: 3),
                  AppText(comment.text,
                      style: Theme.of(context).textTheme.bodyMedium),
                  if (onDelete != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline_rounded,
                            size: 16, color: AppColors.textMuted),
                        label: const AppText('Apagar',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.textMuted)),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: const Size(0, 28),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CommentInput extends StatelessWidget {
  const CommentInput(
      {super.key, required this.controller, required this.onSend});

  final TextEditingController controller;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.navBar,
        border: Border(top: BorderSide(color: AppColors.surfaceBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  onSubmitted: (_) => onSend(),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: tr('Escreve um comentário…'),
                    hintStyle: const TextStyle(color: AppColors.textSubtle),
                    filled: true,
                    fillColor: AppColors.glass,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(23),
                  boxShadow: AppColors.primaryGlow,
                ),
                child: IconButton(
                  tooltip: tr('Enviar comentário'),
                  icon: const Icon(Icons.send_rounded,
                      color: Colors.white, size: 20),
                  onPressed: onSend,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
