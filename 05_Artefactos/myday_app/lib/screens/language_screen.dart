import 'package:flutter/material.dart';

import '../controllers/settings_controller.dart';
import '../utils/app_colors.dart';
import '../utils/app_routes.dart';
import '../utils/app_theme.dart';
import '../utils/messages.dart';
import '../utils/translations.dart';
import '../widgets/app_background.dart';
import '../widgets/app_text.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/gradient_button.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/screen_title.dart';

/// Escolha da língua da app (ecrã 11 do mockup). Abre-se no Perfil ou no
/// globo das Boas-vindas.
class LanguageScreen extends StatefulWidget {
  const LanguageScreen(
      {super.key, required this.settingsController, this.showNavBar = false});

  final SettingsController settingsController;

  /// Quando se abre no Perfil, a barra de navegação fica em baixo (Perfil ativo).
  final bool showNavBar;

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  static const int _profileTab = 3;

  late AppLanguage _selected = widget.settingsController.language;

  void _save() {
    widget.settingsController.setLanguage(_selected);
    showMessage(context,
        tr('Língua alterada para {}.', [tr(_selected.portugueseName)]));
    Navigator.pop(context);
  }

  void _openTab(int index) {
    if (index == _profileTab) {
      Navigator.pop(context);
      return;
    }
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false,
        arguments: index);
  }

  @override
  Widget build(BuildContext context) {
    const languages = AppLanguage.values;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: !widget.showNavBar,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: RoundIconButton(
                        icon: Icons.chevron_left_rounded,
                        tooltip: 'Voltar',
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const ScreenTitle('Língua'),
                    const SizedBox(height: 12),
                    const AppText(
                      'Escolhe a língua da app. Os teus registos ficam na língua em que os escreveste.',
                      style: TextStyle(
                          fontSize: 15,
                          height: 1.45,
                          color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 18),
                    // Todas as línguas num só cartão, separadas por linhas (mockup 11).
                    Container(
                      decoration: AppTheme.card(
                          radius: 22, borderColor: AppColors.glassBorder),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (final (index, language)
                              in languages.indexed) ...[
                            if (index > 0)
                              const Divider(
                                  height: 1, color: AppColors.glassBorder),
                            // As línguas ainda sem tradução aparecem, mas não se escolhem.
                            _LanguageOption(
                              language: language,
                              isSelected: language == _selected,
                              onTap: language.isTranslated
                                  ? () => setState(() => _selected = language)
                                  : null,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const AppText(
                      'Também podes mudar a língua no ecrã de boas-vindas, no botão com o globo.',
                      style: TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: GradientButton(
                    label: 'Guardar', height: 58, onPressed: _save),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: widget.showNavBar
          ? BottomNavBar(
              currentIndex: _profileTab,
              onTap: _openTab,
              onCreateEntry: () =>
                  Navigator.pushNamed(context, AppRoutes.newEntry),
            )
          : null,
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption(
      {required this.language, required this.isSelected, required this.onTap});

  final AppLanguage language;
  final bool isSelected;

  /// null quando a língua ainda não está traduzida.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: isSelected,
      button: true,
      enabled: onTap != null,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: Material(
          color: isSelected ? const Color(0x263A93FF) : Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor:
                        isSelected ? AppColors.primary : AppColors.glass,
                    child: AppText(
                      language.code,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          language.nativeName,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white),
                        ),
                        AppText(
                          language.isTranslated
                              ? tr(language.portugueseName)
                              : tr('{} · Em breve',
                                  [tr(language.portugueseName)]),
                          style: const TextStyle(
                              fontSize: 14, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isSelected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    size: 26,
                    color: isSelected
                        ? AppColors.primaryLight
                        : AppColors.textSubtle,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
