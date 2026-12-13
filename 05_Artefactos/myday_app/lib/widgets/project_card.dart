import 'package:flutter/material.dart';

import '../models/project.dart';
import '../models/study_group.dart';
import '../models/user.dart';
import '../utils/app_colors.dart';
import '../utils/app_images.dart';
import '../utils/translations.dart';
import 'app_text.dart';
import 'person_avatar.dart';
import 'tags.dart';

class ProjectCard extends StatelessWidget {
  const ProjectCard({
    super.key,
    required this.project,
    required this.entriesCount,
    required this.lastActivity,
    required this.onTap,
    this.isMine = true,
  });

  final Project project;

  /// Os projetos de outras pessoas mostram "Público" a azul (mockup 08).
  final bool isMine;
  final int entriesCount;
  final String lastActivity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.surfaceBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 112,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image(
                      image: AppImages.provider(project.coverImage),
                      fit: BoxFit.cover,
                      errorBuilder: AppImages.fallback),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: VisibilityBadge(
                      visibility: project.visibility,
                      onImage: true,
                      showIcon: false,
                      large: true,
                      highlightPublic: !isMine,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    project.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium
                        ?.copyWith(fontSize: 17, height: 1.2),
                  ),
                  const SizedBox(height: 3),
                  AppText(
                    '${tr(entriesCount == 1 ? '1 registo' : '$entriesCount registos')} · ${tr(lastActivity)}',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StudyGroupCard extends StatelessWidget {
  const StudyGroupCard(
      {super.key, required this.group, required this.onTap, this.currentUser});

  final StudyGroup group;
  final VoidCallback onTap;

  /// Quem tem a sessão: nos grupos criados por ele aparece "Criado por ti".
  final User? currentUser;

  /// Como no mockup: "4 membros · 1 projeto partilhado" ou "Criado por ti".
  String get _subtitle {
    final me = currentUser;
    if (me != null && group.owner.isSamePerson(me)) return 'Criado por ti';
    final members =
        group.membersCount == 1 ? '1 membro' : '${group.membersCount} membros';
    final shared = group.sharedProjects == 1
        ? '1 projeto partilhado'
        : '${group.sharedProjects} projetos partilhados';
    return '${tr(members)} · ${tr(shared)}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final preview = group.previewMembers;
    final extraMembers = group.membersCount - preview.length;

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.surfaceBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
          child: Row(
            children: [
              SizedBox(
                width: 14 + 27.0 * preview.length + (extraMembers > 0 ? 27 : 0),
                height: 41,
                child: Stack(
                  children: [
                    for (var i = 0; i < preview.length; i++)
                      Positioned(
                          left: 27.0 * i,
                          child: _MemberAvatar(user: preview[i])),
                    if (extraMembers > 0)
                      Positioned(
                        left: 27.0 * preview.length,
                        child: _MemberAvatar(label: '+$extraMembers'),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(group.name,
                        style: textTheme.titleMedium
                            ?.copyWith(fontSize: 17, height: 1.2)),
                    const SizedBox(height: 4),
                    AppText(_subtitle,
                        style: textTheme.bodyMedium
                            ?.copyWith(color: AppColors.textMuted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.textSubtle),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemberAvatar extends StatelessWidget {
  const _MemberAvatar({this.user, this.label});

  final User? user;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final person = user;
    return Container(
      width: 41,
      height: 41,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF26272E),
        border: Border.all(color: AppColors.surface, width: 2),
      ),
      alignment: Alignment.center,
      child: person != null
          ? PersonAvatar.user(person, radius: 18.5)
          : AppText(
              label ?? '',
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textSecondary),
            ),
    );
  }
}
