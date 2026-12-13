import 'package:flutter/material.dart';

import '../controllers/diary_controller.dart';
import '../controllers/load_status.dart';
import '../controllers/project_controller.dart';
import '../models/entry_visibility.dart';
import '../utils/app_colors.dart';
import '../utils/app_routes.dart';
import '../utils/translations.dart';
import '../widgets/app_text.dart';
import '../widgets/choice_tabs.dart';
import '../widgets/gradient_button.dart';
import '../widgets/project_card.dart';
import '../widgets/screen_title.dart';
import '../widgets/section_header.dart';
import '../widgets/status_views.dart';

class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({
    super.key,
    required this.projectController,
    required this.diaryController,
    required this.onBack,
    required this.onNewProject,
    this.isGuest = false,
  });

  /// O convidado vê só os projetos públicos: sem filtros nem botão Novo.
  final bool isGuest;
  final ProjectController projectController;

  /// Usado para contar os registos de cada projeto.
  final DiaryController diaryController;
  final VoidCallback onBack;
  final VoidCallback onNewProject;

  static const List<EntryVisibility?> _filters = [
    null,
    EntryVisibility.private,
    EntryVisibility.friends,
    EntryVisibility.public,
  ];

  static String _filterLabel(EntryVisibility? visibility) {
    return switch (visibility) {
      null => 'Todos',
      EntryVisibility.private => 'Privados',
      EntryVisibility.friends => 'Só amigos',
      EntryVisibility.public => 'Públicos',
    };
  }

  /// O filtro escolhido mostra quantos projetos tem, por exemplo "Só amigos · 2".
  String _labelWithCount(EntryVisibility? visibility) {
    final label = _filterLabel(visibility);
    if (visibility == null || visibility != projectController.filter) {
      return label;
    }
    return '${tr(label)} · ${projectController.projects.length}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([projectController, diaryController]),
      builder: (context, _) {
        final projects = projectController.projects;
        final status = projectController.status;

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Row(
              children: [
                Expanded(
                    child: ScreenTitle(
                        isGuest ? 'Projetos públicos' : 'Projetos')),
                if (!isGuest)
                  GradientButton(
                    label: 'Novo',
                    icon: Icons.add_rounded,
                    height: 42,
                    expand: false,
                    onPressed: onNewProject,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (isGuest)
              const AppText(
                'Como convidado vês os projetos públicos da comunidade. Cria uma conta para teres os teus.',
                style: TextStyle(
                    fontSize: 14, height: 1.4, color: AppColors.textMuted),
              )
            else
              ChoiceTabs<EntryVisibility?>(
                options: _filters,
                selected: projectController.filter,
                labelOf: _labelWithCount,
                onSelected: projectController.setFilter,
              ),
            const SizedBox(height: 16),
            if (projects.isEmpty && status == LoadStatus.loading)
              const LoadingView(message: 'A carregar os projetos…')
            else if (projects.isEmpty && status == LoadStatus.error)
              ErrorView(
                message: projectController.errorMessage ??
                    'Não foi possível carregar os projetos.',
                onRetry: projectController.load,
              )
            else if (projects.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: AppText(
                  isGuest
                      ? 'Ainda não há projetos públicos.'
                      : 'Não há projetos com este filtro.',
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              )
            else
              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.87,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final project in projects)
                    ProjectCard(
                      project: project,
                      entriesCount: diaryController
                          .entriesForProject(project.name)
                          .length,
                      lastActivity:
                          diaryController.lastActivityFor(project.name),
                      onTap: () => Navigator.pushNamed(
                          context, AppRoutes.projectDetail,
                          arguments: project),
                    ),
                ],
              ),
            const SizedBox(height: 20),
            SectionHeader(
              title: 'Grupos',
              actionLabel: 'Ver todos',
              onAction: () => Navigator.pushNamed(context, AppRoutes.groups),
            ),
            const SizedBox(height: 8),
            for (final group in projectController.myGroups.take(2)) ...[
              StudyGroupCard(
                group: group,
                currentUser: projectController.currentUser,
                onTap: () => Navigator.pushNamed(context, AppRoutes.groupDetail,
                    arguments: group),
              ),
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}
