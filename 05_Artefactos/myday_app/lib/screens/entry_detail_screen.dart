import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controllers/auth_controller.dart';
import '../controllers/diary_controller.dart';
import '../data/api_config.dart';
import '../data/pdf_export.dart';
import '../models/comment.dart';
import '../models/entry.dart';
import '../utils/app_colors.dart';
import '../utils/app_exception.dart';
import '../utils/app_routes.dart';
import '../utils/messages.dart';
import '../utils/translations.dart';
import '../widgets/app_text.dart';
import '../widgets/entry_detail_widgets.dart';
import '../widgets/guest_prompt.dart';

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
  Entry get _entry =>
      widget.diaryController.entryById(widget.entry.id) ?? widget.entry;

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
    if (!await ensureAccount(
        context, widget.authController, 'editar registos')) {
      return;
    }
    if (!mounted) return;
    Navigator.pushNamed(context, AppRoutes.editEntry, arguments: _entry);
  }

  Future<void> _delete() async {
    if (!await ensureAccount(
        context, widget.authController, 'apagar registos')) {
      return;
    }
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const AppText('Apagar registo?'),
        content: AppText(tr(
            '«{}» e os seus comentários deixam de existir. Não é possível desfazer.',
            [_entry.title])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const AppText('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const AppText('Apagar',
                style: TextStyle(color: AppColors.error)),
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

  Future<void> _deleteComment(Comment comment) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Apagar comentário?',
      message: 'O comentário deixa de aparecer neste registo.',
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.diaryController.deleteComment(_entry, comment);
      if (mounted) showMessage(context, 'Comentário apagado.');
    } on AppException catch (error) {
      if (mounted) await showErrorAlert(context, error);
    }
  }

  Future<void> _sendComment() async {
    if (_commentController.text.trim().isEmpty) return;
    if (!await ensureAccount(context, widget.authController, 'comentar')) {
      return;
    }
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
    if (!await ensureAccount(
        context, widget.authController, 'guardar favoritos')) {
      return;
    }
    try {
      await widget.diaryController.toggleFavorite(_entry);
    } on AppException catch (error) {
      if (mounted) await showErrorAlert(context, error);
    }
  }

  /// Cria o PDF do registo e abre a folha de partilha do telemóvel.
  Future<void> _exportPdf() async {
    try {
      final bytes = await PdfExport.entry(_entry);
      await PdfExport.share(bytes, '${PdfExport.fileName(_entry.title)}.pdf');
    } catch (_) {
      if (mounted) {
        await showAlert(context,
            title: 'Não foi possível exportar',
            message: 'Tenta outra vez dentro de momentos.');
      }
    }
  }

  /// Abre o vídeo ou o áudio no leitor do telemóvel (ou no navegador).
  Future<void> _openMedia(String path) async {
    final url = Uri.parse('${ApiConfig.baseUrl}$path');
    final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      await showAlert(context,
          title: 'Não foi possível abrir',
          message: 'Confirma que a API está a correr.');
    }
  }

  void _openProject() {
    final project = widget.diaryController.projectNamed(_entry.project);
    if (project == null) {
      showAlert(context,
          title: 'Projeto não encontrado',
          message: 'Este projeto já não existe.');
      return;
    }
    Navigator.pushNamed(context, AppRoutes.projectDetail, arguments: project);
  }

  void _openMap() {
    if (!_entry.hasCoordinates) {
      showAlert(
        context,
        title: 'Sem posição GPS',
        message:
            'Este registo foi guardado sem localização do telemóvel, por isso não aparece no mapa.',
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
                      child: EntryHeroImage(
                        // As fotos do registo; sem fotos, a imagem da disciplina.
                        images: entry.photos.isEmpty
                            ? [if (entry.imagePath != null) entry.imagePath!]
                            : [for (final photo in entry.photos) photo.path],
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
                          EntryInfo(
                              entry: entry,
                              onProjectTap: _openProject,
                              onMapTap: _openMap),
                          if (entry.videoPath != null) ...[
                            const SizedBox(height: 10),
                            EntryMediaRow(
                                isVideo: true,
                                onOpen: () => _openMedia(entry.videoPath!)),
                          ],
                          if (entry.audioPath != null) ...[
                            const SizedBox(height: 10),
                            EntryMediaRow(
                                isVideo: false,
                                onOpen: () => _openMedia(entry.audioPath!)),
                          ],
                          const SizedBox(height: 14),
                          EntryActionsBar(
                            entry: entry,
                            onFavorite: _toggleFavorite,
                            onExport: _exportPdf,
                          ),
                          const SizedBox(height: 16),
                          AppText('Comentários',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 12),
                          if (_loadingComments && entry.comments.isEmpty)
                            const Center(child: CircularProgressIndicator())
                          else if (_commentsError != null &&
                              entry.comments.isEmpty)
                            Row(
                              children: [
                                Expanded(
                                  child: AppText(_commentsError!,
                                      style: const TextStyle(
                                          color: AppColors.error)),
                                ),
                                TextButton(
                                    onPressed: _retryComments,
                                    child: const AppText('Tentar novamente')),
                              ],
                            )
                          else if (entry.comments.isEmpty)
                            const AppText('Ainda não há comentários.',
                                style: TextStyle(color: AppColors.textMuted)),
                          for (final comment in entry.comments)
                            CommentTile(
                              comment: comment,
                              onDelete: widget.diaryController
                                      .canDeleteComment(entry, comment)
                                  ? () => _deleteComment(comment)
                                  : null,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              CommentInput(
                  controller: _commentController, onSend: _sendComment),
            ],
          );
        },
      ),
    );
  }
}
