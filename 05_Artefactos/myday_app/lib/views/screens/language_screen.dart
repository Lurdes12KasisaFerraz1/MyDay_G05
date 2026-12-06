import 'package:flutter/material.dart';

import '../../controllers/settings_controller.dart';
import '../../utils/app_colors.dart';
import '../../utils/messages.dart';
import '../widgets/app_background.dart';
import '../widgets/gradient_button.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/screen_title.dart';

/// Escolha da língua da app (ecrã 11 do mockup). Abre-se no Perfil ou no
/// globo das Boas-vindas.
class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key, required this.settingsController});

  final SettingsController settingsController;

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  late AppLanguage _selected = widget.settingsController.language;

  void _save() {
    widget.settingsController.setLanguage(_selected);
    showMessage(
      context,
      _selected.isTranslated
          ? 'Língua alterada para ${_selected.portugueseName}.'
          : 'Guardámos a tua escolha. A tradução para ${_selected.portugueseName} ainda está a ser feita.',
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Row(
                children: [
                  RoundIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Voltar',
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(child: ScreenTitle('Língua')),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Escolhe a língua da app. Os teus registos ficam na língua em que os escreveste.',
                style: TextStyle(fontSize: 15, height: 1.45, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 18),
              for (final language in AppLanguage.values) ...[
                _LanguageOption(
                  language: language,
                  isSelected: language == _selected,
                  onTap: () => setState(() => _selected = language),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 8),
              const Text(
                'Também podes mudar a língua no ecrã de boas-vindas, no botão com o globo.',
                style: TextStyle(fontSize: 13, height: 1.4, color: AppColors.textMuted),
              ),
              const SizedBox(height: 20),
              GradientButton(label: 'Guardar', onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({required this.language, required this.isSelected, required this.onTap});

  final AppLanguage language;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: isSelected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.surfaceBorder,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.glass,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  language.code,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      language.nativeName,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    Text(language.portugueseName, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              Icon(
                isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                color: isSelected ? AppColors.primary : AppColors.textSubtle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
