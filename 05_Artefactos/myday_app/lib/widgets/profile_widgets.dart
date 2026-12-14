import 'package:flutter/material.dart';

import '../controllers/settings_controller.dart';
import '../models/user.dart';
import '../utils/app_colors.dart';
import '../utils/app_theme.dart';
import 'app_text.dart';

/// Partes do ecrã Perfil: números, conquistas e privacidade e permissões.
class ProfileStatsCard extends StatelessWidget {
  const ProfileStatsCard(
      {super.key, required this.user, this.onFollowers, this.onFollowing});

  final User user;

  /// Tocar em Seguidores / A seguir abre a lista dessas pessoas.
  final VoidCallback? onFollowers;
  final VoidCallback? onFollowing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: AppTheme.card(),
      child: IntrinsicHeight(
        child: Row(
          children: [
            ProfileStat(value: user.entriesCount, label: 'Registos'),
            const VerticalDivider(color: AppColors.surfaceBorder, width: 1),
            ProfileStat(
                value: user.followers, label: 'Seguidores', onTap: onFollowers),
            const VerticalDivider(color: AppColors.surfaceBorder, width: 1),
            ProfileStat(
                value: user.following, label: 'A seguir', onTap: onFollowing),
          ],
        ),
      ),
    );
  }
}

class ProfileStat extends StatelessWidget {
  const ProfileStat(
      {super.key, required this.value, required this.label, this.onTap});

  final int value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: [
            AppText(
              '$value',
              style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Colors.white),
            ),
            AppText(label,
                style:
                    const TextStyle(fontSize: 14, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

class AchievementsRow extends StatelessWidget {
  const AchievementsRow(
      {super.key, required this.streakDays, required this.hasPublicProject});

  final int streakDays;
  final bool hasPublicProject;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AchievementTile(
          icon: Icons.local_fire_department_rounded,
          label: '7 dias seguidos',
          color: AppColors.gold,
          unlocked: streakDays >= 7,
        ),
        const SizedBox(width: 10),
        AchievementTile(
          icon: Icons.public_rounded,
          label: '1.º projeto público',
          color: AppColors.link,
          unlocked: hasPublicProject,
        ),
        const SizedBox(width: 10),
        AchievementTile(
          icon: Icons.emoji_events_outlined,
          label: '30 dias seguidos',
          color: AppColors.gold,
          unlocked: streakDays >= 30,
        ),
      ],
    );
  }
}

class AchievementTile extends StatelessWidget {
  const AchievementTile({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.unlocked,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: AppTheme.card(radius: 18),
        child: Column(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: unlocked ? color.withAlpha(41) : AppColors.glass,
              child: Icon(unlocked ? icon : Icons.lock_outline_rounded,
                  color: unlocked ? color : AppColors.textSubtle),
            ),
            const SizedBox(height: 8),
            AppText(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: unlocked ? Colors.white : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SettingsCard extends StatelessWidget {
  const SettingsCard({
    super.key,
    required this.settings,
    required this.onLanguage,
    required this.onExport,
    required this.onDeleteAccount,
    this.onChangePassword,
  });

  final SettingsController settings;
  final VoidCallback onLanguage;
  final VoidCallback onExport;
  final VoidCallback onDeleteAccount;

  /// Mudar a palavra-passe (só aparece se for dado).
  final VoidCallback? onChangePassword;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.card(),
      clipBehavior: Clip.antiAlias,
      // Material transparente: os ListTile pintam o toque aqui e não por
      // baixo do fundo do cartão (senão o Flutter avisa que fica invisível).
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            SettingSwitch(
              title: 'Localização',
              subtitle: 'Só quando adicionas a um registo',
              value: settings.locationEnabled,
              onChanged: settings.setLocation,
            ),
            SettingSwitch(
              title: 'Microfone',
              subtitle: 'Para juntar áudio ou vídeo a um registo',
              value: settings.microphoneEnabled,
              onChanged: settings.setMicrophone,
            ),
            SettingSwitch(
              title: 'Lembretes diários',
              subtitle: 'Avisos dos grupos e da sequência de dias',
              value: settings.remindersEnabled,
              onChanged: settings.setReminders,
            ),
            // Como no mockup: globo, "Língua" e a língua atual à direita.
            ListTile(
              leading:
                  const Icon(Icons.language_rounded, color: AppColors.textMuted),
              minLeadingWidth: 24,
              title: const AppText(
                'Língua',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppText(settings.language.nativeName,
                      style: const TextStyle(
                          fontSize: 14, color: AppColors.textMuted)),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right_rounded,
                      color: AppColors.textMuted),
                ],
              ),
              onTap: onLanguage,
            ),
            const Divider(height: 1, color: AppColors.surfaceBorder),
            ListTile(
              title: const AppText(
                'Exportar os meus dados',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white),
              ),
              trailing:
                  const Icon(Icons.download_rounded, color: AppColors.textMuted),
              onTap: onExport,
            ),
            if (onChangePassword != null) ...[
              const Divider(height: 1, color: AppColors.surfaceBorder),
              ListTile(
                title: const AppText(
                  'Mudar palavra-passe',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white),
                ),
                trailing: const Icon(Icons.lock_reset_rounded,
                    color: AppColors.textMuted),
                onTap: onChangePassword,
              ),
            ],
            const Divider(height: 1, color: AppColors.surfaceBorder),
            ListTile(
              title: const AppText(
                'Apagar conta',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.error),
              ),
              onTap: onDeleteAccount,
            ),
          ],
        ),
      ),
    );
  }
}

class SettingSwitch extends StatelessWidget {
  const SettingSwitch({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SwitchListTile(
          title: AppText(
            title,
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          subtitle:
              AppText(subtitle, style: Theme.of(context).textTheme.bodySmall),
          value: value,
          // Interruptor do mockup: bola branca, azul ligado e cinzento desligado.
          activeTrackColor: AppColors.primary,
          activeThumbColor: Colors.white,
          inactiveThumbColor: Colors.white,
          inactiveTrackColor: const Color(0x38FFFFFF),
          trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
          onChanged: onChanged,
        ),
        const Divider(height: 1, color: AppColors.surfaceBorder),
      ],
    );
  }
}
