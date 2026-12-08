import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/diary_controller.dart';
import '../../models/comment.dart';
import '../../models/entry.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_exception.dart';
import '../../utils/app_routes.dart';
import '../../utils/date_formatter.dart';
import '../../utils/messages.dart';
import '../widgets/guest_prompt.dart';
import '../widgets/person_avatar.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/tags.dart';

class EntryDetailScreen extends StatefulWidget {
  const EntryDetailScreen({
    super.key,
    required this.entry,
    required this.diaryController,
    required this.authController,
  });

  final Entry entry;
  final DiaryController diaryController;
  final AuthController authController;

  @override
  State<EntryDetailScreen> createState() => _EntryDetailScreenState();
}

class _EntryDetailScreenState extends State<EntryDetailScreen> {
  final _commentController = TextEditingController();
  bool _loadingComments = true;
  String? _commentsError;
  bool _isDeleting = false;

  /// A versão mais recente do registo (por exemplo depois de o editar).
  Entry get _entry => widget.diaryController.entryById(widget.entry.id) ?? widget.entry;

  @override
  void initState() {
    super.initState();
    _fetchComments();
  }

  void _retryComments() {
    setState(() {
      _loadingComments = true;
      _commentsError = null;
    });
    _fetchComments();
  }

  Future<void> _fetchComments() async {
    try {
      await widget.diaryController.loadComments(_entry);
    } on AppException catch (error) {
      _commentsError = error.message;
    }
    if (mounted) setState(() => _loadingComments = false);
  }

  Future<void> _edit() async {
    if (!await ensureAccount(context, widget.authController, 'editar registos')) return;
    if (!mounted) return;
    Navigator.pushNamed(context, AppRoutes.editEntry, arguments: _entry);
  }

  Future<void> _delete() async {
    if (!await ensureAccount(context, widget.authController, 'apagar registos')) return;
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Apagar registo?'),
        content: Text('«${_entry.title}» e os seus comentários deixam de existir. Não é possível desfazer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Apagar', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await widget.diaryController.deleteEntry(_entry);
      if (!mounted) return;
      showMessage(context, 'Registo apagado.');
      Navigator.pop(context);
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      await showErrorAlert(context, error);
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _sendComment() async {
    if (_commentController.text.trim().isEmpty) return;
    if (!await ensureAccount(context, widget.authController, 'comentar')) return;
    if (!mounted) return;

    try {
      await widget.diaryController.addComment(_entry, _commentController.text);
      if (!mounted) return;
      _commentController.clear();
      FocusScope.of(context).unfocus();
    } on AppException catch (error) {
      if (mounted) await showErrorAlert(context, error);
    }
  }

  Future<void> _toggleFavorite() async {
    if (!await ensureAccount(context, widget.authController, 'guardar favoritos')) return;
    try {
      await widget.diaryController.toggleFavorite(_entry);
    } on AppException catch (error) {
      if (mounted) await showErrorAlert(context, error);
    }
  }

  void _openProject() {
    final project = widget.diaryController.projectNamed(_entry.project);
    if (project == null) {
      showAlert(context, title: 'Projeto não encontrado', message: 'Este projeto já não existe.');
      return;
    }
    Navigator.pushNamed(context, AppRoutes.projectDetail, arguments: project);
  }

  void _openMap() {
    if (!_entry.hasCoordinates) {
      showAlert(
        context,
        title: 'Sem posição GPS',
        message: 'Este registo foi guardado sem localização do telemóvel, por isso não aparece no mapa.',
      );
      return;
    }
    Navigator.pushNamed(context, AppRoutes.map, arguments: _entry);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListenableBuilder(
        listenable: widget.diaryController,
        builder: (context, _) {
          final entry = _entry;

          return Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: _HeroImage(
                        imagePath: entry.imagePath,
                        isDeleting: _isDeleting,
                        canEdit: widget.diaryController.canEdit(entry),
                        onEdit: _edit,
                        onDelete: _delete,
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                      sliver: SliverList.list(
                        children: [
                          _EntryInfo(entry: entry, onProjectTap: _openProject, onMapTap: _openMap),
                          const SizedBox(height: 14),
                          _ActionsBar(
                            entry: entry,
                            onFavorite: _toggleFavorite,
                            onExport: () => showNotAvailable(context, 'A exportação em PDF'),
                          ),
                          const SizedBox(height: 16),
                          Text('Comentários', style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 12),
                          if (_loadingComments && entry.comments.isEmpty)
                            const Center(child: CircularProgressIndicator())
                          else if (_commentsError != null && entry.comments.isEmpty)
                            Row(
                              children: [
                                Expanded(
                                  child: Text(_commentsError!, style: const TextStyle(color: AppColors.error)),
                                ),
                                TextButton(onPressed: _retryComments, child: const Text('Tentar novamente')),
                              ],
                            )
                          else if (entry.comments.isEmpty)
                            const Text('Ainda não há comentários.', style: TextStyle(color: AppColors.textMuted)),
                          for (final comment in entry.comments) _CommentTile(comment: comment),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _CommentInput(controller: _commentController, onSend: _sendComment),
            ],
          );
        },
      ),
    );
  }
}

class _HeroImage extends StatelessWidget {
  const _HeroImage({
    required this.imagePath,
    required this.isDeleting,
    required this.canEdit,
    required this.onEdit,
    required this.onDelete,
  });

  final String? imagePath;
  final bool isDeleting;

  /// Só o dono do projeto (ou um administrador) vê editar e apagar.
  final bool canEdit;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 290,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (imagePath != null)
            Image.asset(imagePath!, fit: BoxFit.cover)
          else
            const ColoredBox(color: AppColors.surface),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x730B0B0E), Colors.transparent, Color(0xCC0B0B0E), AppColors.background],
                stops: [0, 0.38, 0.82, 1],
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
                      RoundIconButton(icon: Icons.edit_outlined, tooltip: 'Editar registo', onPressed: onEdit),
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
                      RoundIconButton(icon: Icons.delete_outline_rounded, tooltip: 'Apagar registo', onPressed: onDelete),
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

class _EntryInfo extends StatelessWidget {
  const _EntryInfo({required this.entry, required this.onProjectTap, required this.onMapTap});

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
              label: Text(entry.project),
              onPressed: onProjectTap,
              backgroundColor: AppColors.glass,
              side: BorderSide.none,
              labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
              visualDensity: VisualDensity.compact,
            ),
            const Spacer(),
            VisibilityBadge(visibility: entry.visibility),
          ],
        ),
        const SizedBox(height: 10),
        Text(entry.title, style: textTheme.headlineMedium?.copyWith(fontSize: 26)),
        const SizedBox(height: 4),
        Text(DateFormatter.shortDateTime(entry.createdAt), style: textTheme.bodySmall),
        if (entry.text.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(entry.text, style: textTheme.bodyLarge),
        ],
        if (entry.location != null) ...[
          const SizedBox(height: 14),
          _LocationRow(location: entry.location!, onMapTap: onMapTap),
        ],
        if (entry.tags.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final tag in entry.tags)
                Text('#$tag', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.link)),
            ],
          ),
        ],
      ],
    );
  }
}

class _LocationRow extends StatelessWidget {
  const _LocationRow({required this.location, required this.onMapTap});

  final String location;
  final VoidCallback onMapTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          const Icon(Icons.place_outlined, size: 20, color: AppColors.link),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              location,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
            ),
          ),
          TextButton(
            onPressed: onMapTap,
            child: const Text('Ver no mapa', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.link)),
          ),
        ],
      ),
    );
  }
}

class _ActionsBar extends StatelessWidget {
  const _ActionsBar({required this.entry, required this.onFavorite, required this.onExport});

  final Entry entry;
  final VoidCallback onFavorite;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border.symmetric(horizontal: BorderSide(color: AppColors.surfaceBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextButton.icon(
              onPressed: onFavorite,
              icon: Icon(
                entry.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: entry.isFavorite ? AppColors.favorite : AppColors.textSecondary,
              ),
              label: Text(entry.isFavorite ? 'Favorito' : 'Favoritar'),
              style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: TextButton.icon(
              onPressed: null,
              icon: const Icon(Icons.chat_bubble_outline_rounded),
              label: Text('${entry.comments.isEmpty ? entry.commentsCount : entry.comments.length}'),
              style: TextButton.styleFrom(disabledForegroundColor: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: TextButton.icon(
              onPressed: onExport,
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('PDF'),
              style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({required this.comment});

  final Comment comment;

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
                  Text(
                    '${comment.authorName} · ${DateFormatter.timeAgo(comment.createdAt)}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                  const SizedBox(height: 3),
                  Text(comment.text, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentInput extends StatelessWidget {
  const _CommentInput({required this.controller, required this.onSend});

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
                    hintText: 'Escreve um comentário…',
                    hintStyle: const TextStyle(color: AppColors.textSubtle),
                    filled: true,
                    fillColor: AppColors.glass,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                  tooltip: 'Enviar comentário',
                  icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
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
