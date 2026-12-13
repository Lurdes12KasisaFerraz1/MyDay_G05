import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/diary_controller.dart';
import '../controllers/settings_controller.dart';
import '../data/pdf_export.dart';
import '../models/people_list.dart';
import '../models/user.dart';
import '../utils/app_colors.dart';
import '../utils/app_exception.dart';
import '../utils/app_routes.dart';
import '../utils/messages.dart';
import '../widgets/account_sheets.dart';
import '../widgets/app_text.dart';
import '../widgets/editable_avatar.dart';
import '../widgets/gradient_button.dart';
import '../widgets/profile_qr_sheet.dart';
import '../widgets/profile_widgets.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/section_header.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.authController,
    required this.diaryController,
    required this.settingsController,
    required this.onBack,
  });

  final AuthController authController;
  final DiaryController diaryController;
  final SettingsController settingsController;
  final VoidCallback onBack;

  void _logout(BuildContext context) {
    authController.logout();
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.welcome, (_) => false);
  }

  /// Cria um PDF com os dados da conta e os registos do diário, e partilha-o.
  Future<void> _exportData(BuildContext context) async {
    final user = authController.currentUser;
    if (user == null) return;
    try {
      final bytes = await PdfExport.diary(user, diaryController.entries);
      await PdfExport.share(
          bytes, 'myday_${PdfExport.fileName(user.name)}.pdf');
    } catch (_) {
      if (context.mounted) {
        await showAlert(context,
            title: 'Não foi possível exportar',
            message: 'Tenta outra vez dentro de momentos.');
      }
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const AppText('Apagar conta?'),
        content: const AppText(
          'A conta é apagada de vez, com os teus registos, projetos, grupos, mensagens e seguidores.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const AppText('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const AppText('Apagar',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await authController.deleteAccount();
      if (!context.mounted) return;
      Navigator.pushNamedAndRemoveUntil(
          context, AppRoutes.welcome, (_) => false);
      showMessage(context, 'A tua conta foi apagada.');
    } on AppException catch (error) {
      if (context.mounted) await showErrorAlert(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = authController.currentUser;
    if (user == null) return const SizedBox.shrink();
    if (user.isGuest) {
      return _GuestProfile(onBack: onBack, onLeave: () => _logout(context));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        // Muda logo quando o perfil é editado.
        ListenableBuilder(
          listenable: authController,
          builder: (context, _) => _ProfileHeader(
            user: authController.currentUser ?? user,
            authController: authController,
          ),
        ),
        const SizedBox(height: 16),
        // Os números vêm da API (refreshProfile) e podem chegar depois.
        ListenableBuilder(
          listenable: authController,
          builder: (context, _) => ProfileStatsCard(
            user: user,
            onFollowers: () => Navigator.pushNamed(context, AppRoutes.people,
                arguments: PeopleList.followers),
            onFollowing: () => Navigator.pushNamed(context, AppRoutes.people,
                arguments: PeopleList.following),
          ),
        ),
        const SizedBox(height: 22),
        const SectionHeader(title: 'Conquistas'),
        const SizedBox(height: 12),
        ListenableBuilder(
          listenable: diaryController,
          builder: (context, _) => AchievementsRow(
            streakDays: diaryController.bestStreak,
            hasPublicProject: diaryController.hasPublicProject,
          ),
        ),
        const SizedBox(height: 22),
        const SectionHeader(title: 'Privacidade e permissões'),
        const SizedBox(height: 12),
        ListenableBuilder(
          listenable: settingsController,
          builder: (context, _) => SettingsCard(
            settings: settingsController,
            onLanguage: () => Navigator.pushNamed(context, AppRoutes.language,
                arguments: true),
            onExport: () => _exportData(context),
            onChangePassword: () =>
                showChangePasswordSheet(context, authController),
            onDeleteAccount: () => _confirmDeleteAccount(context),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: () => _logout(context),
            child: const AppText(
              'Terminar sessão',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user, required this.authController});

  final User user;
  final AuthController authController;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration:
              const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
          child: EditableAvatar(authController: authController, radius: 29),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                user.name,
                style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    color: Colors.white),
              ),
              const SizedBox(height: 2),
              AppText(user.course,
                  style: const TextStyle(
                      fontSize: 14, color: AppColors.textMuted)),
              if (user.isAdmin) ...[
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                      color: AppColors.gold,
                      borderRadius: BorderRadius.circular(999)),
                  child: AppText(
                    user.role.label,
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF3D2800)),
                  ),
                ),
              ],
            ],
          ),
        ),
        RoundIconButton(
          icon: Icons.edit_outlined,
          tooltip: 'Editar perfil',
          onPressed: () => showEditProfileSheet(context, authController),
        ),
        const SizedBox(width: 8),
        RoundIconButton(
          icon: Icons.qr_code_2_rounded,
          tooltip: 'Partilhar código QR',
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            backgroundColor: AppColors.surface,
            builder: (_) => ProfileQrSheet(user: user),
          ),
        ),
      ],
    );
  }
}

class _GuestProfile extends StatelessWidget {
  const _GuestProfile({required this.onBack, required this.onLeave});

  final VoidCallback onBack;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const SizedBox(height: 40),
        const CircleAvatar(
          radius: 40,
          backgroundColor: AppColors.glass,
          child: Icon(Icons.person_outline_rounded,
              size: 40, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        AppText('Modo convidado',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        const AppText(
          'Podes ver a comunidade e os projetos. Para guardar registos, comentar e ter perfil, cria uma conta.',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 15, height: 1.45, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        GradientButton(
          label: 'Criar conta',
          showArrow: true,
          onPressed: () => Navigator.pushNamed(context, AppRoutes.signup),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: onLeave,
            child: const AppText(
              'Sair do modo convidado',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted),
            ),
          ),
        ),
      ],
    );
  }
}
