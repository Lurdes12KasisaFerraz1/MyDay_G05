import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/settings_controller.dart';
import '../utils/app_colors.dart';
import '../utils/app_images.dart';
import '../utils/app_routes.dart';
import '../utils/translations.dart';
import '../widgets/app_text.dart';
import '../widgets/gradient_button.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen(
      {super.key,
      required this.authController,
      required this.settingsController});

  final AuthController authController;
  final SettingsController settingsController;

  void _continueAsGuest(BuildContext context) {
    authController.continueAsGuest();
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(AppImages.welcome,
              fit: BoxFit.cover, errorBuilder: AppImages.fallback),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x4D0B0B0E),
                  Color(0x330B0B0E),
                  Color(0xC70B0B0E),
                  Color(0xF70B0B0E),
                  AppColors.background
                ],
                stops: [0, 0.3, 0.56, 0.78, 1],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const _Logo(),
                      const Spacer(),
                      // Globo com a língua atual: abre o ecrã Língua.
                      ListenableBuilder(
                        listenable: settingsController,
                        builder: (context, _) => _LanguageChip(
                          code: settingsController.language.code,
                          onTap: () =>
                              Navigator.pushNamed(context, AppRoutes.language),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  const _Headline(),
                  const SizedBox(height: 16),
                  const AppText(
                    'Regista o que aprendes com fotos, áudio e notas, organiza por projeto '
                    'e partilha com a tua turma.',
                    style: TextStyle(
                        fontSize: 16, height: 1.5, color: Color(0xD1FFFFFF)),
                  ),
                  const SizedBox(height: 16),
                  const Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FeatureChip(
                          icon: Icons.photo_camera_outlined,
                          label: 'Fotos e áudio'),
                      _FeatureChip(
                          icon: Icons.calendar_today_outlined,
                          label: 'Calendário'),
                      _FeatureChip(
                          icon: Icons.people_outline_rounded,
                          label: 'Partilha com a turma'),
                    ],
                  ),
                  const SizedBox(height: 24),
                  GradientButton(
                    label: 'Começar',
                    showArrow: true,
                    height: 58,
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.signup),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: OutlinedButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, AppRoutes.login),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: const Color(0x1FFFFFFF),
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0x4DFFFFFF)),
                        shape: const StadiumBorder(),
                        textStyle: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      child: const AppText('Já tenho conta · Entrar'),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: TextButton.icon(
                      onPressed: () => _continueAsGuest(context),
                      icon: const Icon(Icons.person_outline_rounded,
                          size: 20, color: AppColors.textSecondary),
                      label: const AppText(
                        'Explorar como convidado',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary),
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

class _LanguageChip extends StatelessWidget {
  const _LanguageChip({required this.code, required this.onTap});

  final String code;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Escolher a língua',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: const Color(0x590B0B0E),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.language_rounded, size: 18, color: Colors.white),
              const SizedBox(width: 8),
              AppText(code,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              const SizedBox(width: 4),
              const Icon(Icons.expand_more_rounded,
                  size: 18, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Image.asset(AppImages.logoIcon, height: 40),
        const SizedBox(width: 10),
        Image.asset(AppImages.logoWordmark, height: 21, semanticLabel: 'MyDay'),
      ],
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline();

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: tr('O teu dia de ')),
          TextSpan(
              text: tr('estudo'),
              style: const TextStyle(color: AppColors.gold)),
          TextSpan(text: tr(', sempre guardado.')),
        ],
      ),
      style: Theme.of(context)
          .textTheme
          .headlineMedium
          ?.copyWith(fontSize: 36, height: 1.12, letterSpacing: -1),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0x1FFFFFFF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x47FFFFFF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: Colors.white),
          const SizedBox(width: 8),
          AppText(label,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white)),
        ],
      ),
    );
  }
}
