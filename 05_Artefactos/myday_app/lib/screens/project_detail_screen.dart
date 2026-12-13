import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/diary_controller.dart';
import '../controllers/project_controller.dart';
import '../models/project.dart';
import '../utils/app_colors.dart';
import '../utils/app_exception.dart';
import '../utils/app_images.dart';
import '../utils/app_routes.dart';
import '../utils/app_theme.dart';
import '../utils/messages.dart';
import '../utils/translations.dart';
import '../widgets/app_text.dart';
import '../widgets/entry_card.dart';
import '../widgets/gradient_button.dart';
import '../widgets/guest_prompt.dart';
import '../widgets/photo_picker.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/section_header.dart';
import '../widgets/tags.dart';

class ProjectDetailScreen extends StatelessWidget {
  const ProjectDetailScreen({
    super.key,
    required this.project,
    required this.diaryController,
    required this.projectController,
    required this.authController,
  });

  final Project project;
  final DiaryController diaryController;
  final ProjectController projectController;
  final AuthController authController;

  /// O projeto como está agora no controlador (por exemplo, depois de mudar a capa).
  Project get _current {
    for (final current in projectController.allProjects) {
      if (current.id == project.id) return current;
    }
    return project;
  }

  Future<void> _changeCover(BuildContext context) async {
    final choice =
        await showCoverPicker(context, selected: _current.coverImage);
    if (choice == null || !context.mounted) return;
    try {
      await projectController.changeCover(_current, choice);
      if (context.mounted) showMessage(context, 'Capa do projeto atualizada.');
    } on AppException catch (error) {
      if (context.mounted) await showErrorAlert(context, error);
    }
  }

  /// Abre o formulário do projeto já preenchido. Depois de guardar, os
  /// registos voltam a ser pedidos (o nome do projeto pode ter mudado).
  Future<void> _edit(BuildContext context) async {
    final updated = await Navigator.pushNamed(context, AppRoutes.editProject,
        arguments: _current);
    if (updated != null) await diaryController.load();
  }

  /// Apaga o projeto com todos os registos, depois de confirmar.
  Future<void> _delete(BuildContext context) async {
    final project = _current;
    final entries = diaryController.entriesForProject(project.name).length;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Apagar projeto?',
      message: tr(
        '«{}» e os seus {} registos (com fotos e comentários) deixam de existir. Não é possível desfazer.',
        [project.name, entries],
      ),
    );
    if (!confirmed || !context.mounted) return;
    try {
      await projectController.deleteProject(project);
      await diaryController.load();
      if (!context.mounted) return;
      showMessage(context, 'Projeto apagado.');
      Navigator.pop(context);
    } on AppException catch (error) {
      if (context.mounted) await showErrorAlert(context, error);
    }
  }

  Future<void> _newEntry(BuildContext context) async {
    if (!await ensureAccount(context, authController, 'guardar registos')) {
      return;
    }
    if (!context.mounted) return;
    if (!diaryController.canEditProject(project)) {
      await showAlert(
        context,
        title: 'Projeto de outra pessoa',
        message:
            'Só podes criar registos nos teus projetos. Cria um projeto teu no separador Projetos.',
      );
      return;
    }
    if (context.mounted) {
      Navigator.pushNamed(context, AppRoutes.newEntry, arguments: project.name);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListenableBuilder(
        listenable: Listenable.merge([diaryController, projectController]),
        builder: (context, _) {
          final project = _current;
          final entries = diaryController.entriesForProject(project.name);
          final subjects = {for (final entry in entries) entry.subject};

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _Cover(
                  project: project,
                  // Só o dono do projeto pode mudar a capa, editar e apagar.
                  onChangeCover: diaryController.canEditProject(project)
                      ? () => _changeCover(context)
                      : null,
                  onEdit: diaryController.canEditProject(project)
                      ? () => _edit(context)
                      : null,
                  onDelete: diaryController.canEditProject(project)
                      ? () => _delete(context)
                      : null,
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                sliver: SliverList.list(
                  children: [
                    AppText(project.description,
                        style: Theme.of(context).textTheme.bodyLarge),
                    const SizedBox(height: 16),
                    _StatsRow(
                      stats: [
                        ('${entries.length}', 'Registos'),
                        (
                          '${entries.where((entry) => entry.hasCoordinates).length}',
                          'Com local'
                        ),
                        (
                          diaryController.lastActivityFor(project.name),
                          'Última atividade'
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final subject in {project.subject, ...subjects})
                          SubjectChip(subject: subject)
                      ],
                    ),
                    const SizedBox(height: 18),
                    GradientButton(
                      label: 'Novo registo neste projeto',
                      icon: Icons.add_rounded,
                      onPressed: () => _newEntry(context),
                    ),
                    const SizedBox(height: 24),
                    SectionHeader(
                      title: 'Registos recentes',
                      counter: entries.length == 1
                          ? '1 registo'
                          : '${entries.length} registos',
                    ),
                    const SizedBox(height: 12),
                    if (entries.isEmpty)
                      const AppText('Ainda não há registos neste projeto.',
                          style: TextStyle(color: AppColors.textMuted)),
                    for (final entry in entries) ...[
                      EntryCard(
                        entry: entry,
                        onTap: () => Navigator.pushNamed(
                            context, AppRoutes.entryDetail,
                            arguments: entry),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover(
      {required this.project,
      required this.onChangeCover,
      required this.onEdit,
      required this.onDelete});

  final Project project;

  /// null quando o projeto não é meu (os botões "Mudar capa", "Editar" e
  /// "Apagar" não aparecem).
  final VoidCallback? onChangeCover;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 280,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image(
              image: AppImages.provider(project.coverImage),
              fit: BoxFit.cover,
              errorBuilder: AppImages.fallback),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x730B0B0E),
                  Colors.transparent,
                  Color(0xE60B0B0E),
                  AppColors.background
                ],
                stops: [0, 0.35, 0.82, 1],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      RoundIconButton(
                        icon: Icons.chevron_left_rounded,
                        tooltip: 'Voltar',
                        onPressed: () => Navigator.pop(context),
                      ),
                      const Spacer(),
                      if (onChangeCover != null)
                        RoundIconButton(
                            icon: Icons.photo_library_outlined,
                            tooltip: 'Mudar capa',
                            onPressed: onChangeCover!),
                      if (onEdit != null) ...[
                        const SizedBox(width: 8),
                        RoundIconButton(
                            icon: Icons.edit_outlined,
                            tooltip: 'Editar projeto',
                            onPressed: onEdit!),
                      ],
                      if (onDelete != null) ...[
                        const SizedBox(width: 8),
                        RoundIconButton(
                            icon: Icons.delete_outline_rounded,
                            tooltip: 'Apagar projeto',
                            onPressed: onDelete!),
                      ],
                    ],
                  ),
                  const Spacer(),
                  VisibilityBadge(
                      visibility: project.visibility,
                      onImage: true,
                      highlightPublic: true),
                  const SizedBox(height: 8),
                  AppText(project.name,
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontSize: 28)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.stats});

  final List<(String value, String label)> stats;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: AppTheme.card(),
      child: Row(
        children: [
          for (final (value, label) in stats)
            Expanded(
              child: Column(
                children: [
                  AppText(value,
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white)),
                  const SizedBox(height: 2),
                  AppText(label, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
