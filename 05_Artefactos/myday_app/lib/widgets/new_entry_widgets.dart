import 'package:flutter/material.dart';

import '../models/entry.dart';
import '../models/entry_visibility.dart';
import '../utils/app_colors.dart';
import '../utils/app_images.dart';
import '../utils/app_theme.dart';
import '../utils/translations.dart';
import 'app_text.dart';
import 'gradient_button.dart';
import 'round_icon_button.dart';

/// Partes do ecrã Novo registo: anexos, pré-visualização da foto, opções e visibilidade.
class AttachmentButtons extends StatelessWidget {
  const AttachmentButtons(
      {super.key, required this.selected, required this.onTap, this.loading});

  final Set<AttachmentType> selected;
  final AttachmentType? loading;
  final ValueChanged<AttachmentType> onTap;

  static const Map<AttachmentType, IconData> _icons = {
    AttachmentType.photo: Icons.photo_camera_outlined,
    AttachmentType.video: Icons.videocam_outlined,
    AttachmentType.audio: Icons.mic_none_rounded,
    AttachmentType.location: Icons.place_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final type in AttachmentType.values) ...[
          Expanded(
            child: AttachmentButton(
              label: type.label,
              icon: _icons[type]!,
              isSelected: selected.contains(type),
              isLoading: loading == type,
              onTap: () => onTap(type),
            ),
          ),
          if (type != AttachmentType.values.last) const SizedBox(width: 10),
        ],
      ],
    );
  }
}

class AttachmentButton extends StatelessWidget {
  const AttachmentButton({
    super.key,
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.isLoading,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? Colors.white : AppColors.textSecondary;

    return Material(
      color: isSelected ? const Color(0x2E3A93FF) : AppColors.glass,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
            color: isSelected ? AppColors.primaryLight : AppColors.glassBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: isLoading ? null : onTap,
        child: SizedBox(
          height: 72,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2))
              else
                Icon(icon, size: 22, color: color),
              const SizedBox(height: 6),
              AppText(label,
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}

/// O vídeo ou o áudio do registo (gravado agora ou já guardado), com um botão para o tirar.
class MediaPreview extends StatelessWidget {
  const MediaPreview(
      {super.key,
      required this.isVideo,
      required this.label,
      required this.onRemove});

  final bool isVideo;

  /// Ex.: "Vídeo gravado · 2,4 MB" ou "Áudio guardado".
  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: AppTheme.card(),
      child: Row(
        children: [
          Icon(isVideo ? Icons.videocam_outlined : Icons.mic_none_rounded,
              color: AppColors.gold),
          const SizedBox(width: 10),
          Expanded(
            child: AppText(label,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: Colors.white)),
          ),
          IconButton(
            tooltip: tr(isVideo ? 'Remover vídeo' : 'Remover áudio'),
            icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

/// Fotografias do registo lado a lado, cada uma com um botão para a tirar.
class PhotoStrip extends StatelessWidget {
  const PhotoStrip({super.key, required this.images, required this.onRemove});

  final List<ImageProvider> images;

  /// Recebe a posição da foto a tirar.
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 110,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: images.length,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) => ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              Image(
                image: images[index],
                width: 110,
                height: 110,
                fit: BoxFit.cover,
                errorBuilder: AppImages.fallback,
              ),
              Positioned(
                top: 4,
                right: 4,
                child: RoundIconButton(
                  icon: Icons.close_rounded,
                  tooltip: 'Remover fotografia',
                  onPressed: () => onRemove(index),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EntryOptionsCard extends StatelessWidget {
  const EntryOptionsCard({
    super.key,
    required this.location,
    required this.discipline,
    required this.project,
    required this.projects,
    required this.onProjectChanged,
    this.onLocationTap,
    this.onDisciplineTap,
  });

  final String location;
  final String discipline;
  final String project;
  final List<String> projects;

  /// null quando o projeto não pode ser trocado (ao editar).
  final ValueChanged<String>? onProjectChanged;

  /// Escolher o local: GPS, escrito à mão ou sem local.
  final VoidCallback? onLocationTap;

  /// Explica que a disciplina vem do projeto (e deixa mudá-la lá).
  final VoidCallback? onDisciplineTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.card(radius: 18),
      child: Column(
        children: [
          EntryOptionRow(label: 'Local', value: location, onTap: onLocationTap),
          EntryOptionRow(
              label: 'Disciplina', value: discipline, onTap: onDisciplineTap),
          EntryOptionRow(
            label: 'Projeto',
            value: project,
            showDivider: false,
            onTap: onProjectChanged == null || projects.isEmpty
                ? null
                : () => _choose<String>(
                      context,
                      title: 'Projeto',
                      options: projects,
                      labelOf: (option) => option,
                      onSelected: onProjectChanged!,
                    ),
          ),
        ],
      ),
    );
  }

  Future<void> _choose<T>(
    BuildContext context, {
    required String title,
    required List<T> options,
    required String Function(T option) labelOf,
    required ValueChanged<T> onSelected,
  }) async {
    final choice = await showModalBottomSheet<T>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: AppText(title,
                  style: Theme.of(sheetContext).textTheme.titleLarge),
            ),
            for (final option in options)
              ListTile(
                title: AppText(labelOf(option),
                    style: const TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(sheetContext, option),
              ),
          ],
        ),
      ),
    );
    if (choice != null) onSelected(choice);
  }
}

class EntryOptionRow extends StatelessWidget {
  const EntryOptionRow(
      {super.key,
      required this.label,
      required this.value,
      this.onTap,
      this.showDivider = true});

  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          border: showDivider
              ? const Border(bottom: BorderSide(color: AppColors.surfaceBorder))
              : null,
        ),
        child: Row(
          children: [
            AppText(
              label,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white),
            ),
            const SizedBox(width: 12),
            // Um local com nome comprido fica cortado com "…" em vez de sair do cartão.
            Expanded(
              child: AppText(
                value,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 15, color: AppColors.textMuted),
              ),
            ),
            if (onTap != null)
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.textSubtle),
          ],
        ),
      ),
    );
  }
}

class VisibilitySelector extends StatelessWidget {
  const VisibilitySelector(
      {super.key, required this.selected, required this.onChanged});

  final EntryVisibility selected;
  final ValueChanged<EntryVisibility> onChanged;

  String get _hint {
    return switch (selected) {
      EntryVisibility.private => 'Só tu vês este registo.',
      EntryVisibility.friends => 'Os teus amigos podem ver e comentar.',
      EntryVisibility.public => 'Qualquer pessoa na comunidade pode ver.',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppText(
          'Quem pode ver',
          style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
        ),
        const SizedBox(height: 8),
        SegmentedButton<EntryVisibility>(
          segments: [
            for (final visibility in EntryVisibility.values)
              ButtonSegment(
                  value: visibility, label: AppText(visibility.label)),
          ],
          selected: {selected},
          showSelectedIcon: false,
          onSelectionChanged: (selection) => onChanged(selection.first),
          style: SegmentedButton.styleFrom(
            backgroundColor: AppColors.glass,
            foregroundColor: AppColors.textSecondary,
            selectedBackgroundColor: const Color(0x29FFFFFF),
            selectedForegroundColor: Colors.white,
            side: const BorderSide(color: AppColors.glassBorder),
          ),
        ),
        const SizedBox(height: 8),
        AppText(_hint, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// O que fazer ao local do registo.
enum LocationChoice { gps, manual, remove }

/// Folha com as formas de juntar o local: GPS, escrito à mão ou tirar.
Future<LocationChoice?> showLocationChoiceSheet(BuildContext context,
    {required bool hasLocation}) {
  return showModalBottomSheet<LocationChoice>(
    context: context,
    backgroundColor: AppColors.surface,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: AppText('Local',
                style: Theme.of(sheetContext).textTheme.titleLarge),
          ),
          ListTile(
            leading:
                const Icon(Icons.my_location_rounded, color: AppColors.link),
            title: const AppText('Usar a minha localização (GPS)',
                style: TextStyle(color: Colors.white)),
            onTap: () => Navigator.pop(sheetContext, LocationChoice.gps),
          ),
          ListTile(
            leading: const Icon(Icons.edit_location_alt_outlined,
                color: AppColors.link),
            title: const AppText('Escrever o local',
                style: TextStyle(color: Colors.white)),
            subtitle: const AppText(
              'Ex.: Biblioteca do IADE (sem GPS)',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            onTap: () => Navigator.pop(sheetContext, LocationChoice.manual),
          ),
          if (hasLocation)
            ListTile(
              leading: const Icon(Icons.location_off_outlined,
                  color: AppColors.error),
              title: const AppText('Tirar o local',
                  style: TextStyle(color: AppColors.error)),
              onTap: () => Navigator.pop(sheetContext, LocationChoice.remove),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

/// Caixa para escrever o nome do local à mão (até 150 caracteres, nta_local).
Future<String?> showPlaceNameDialog(BuildContext context, {String? initial}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _PlaceNameDialog(initial: initial),
  );
}

class _PlaceNameDialog extends StatefulWidget {
  const _PlaceNameDialog({this.initial});

  final String? initial;

  @override
  State<_PlaceNameDialog> createState() => _PlaceNameDialogState();
}

class _PlaceNameDialogState extends State<_PlaceNameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: const AppText('Escrever o local'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 150,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _save(),
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(hintText: tr('Ex.: Biblioteca do IADE')),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const AppText('Cancelar')),
        TextButton(onPressed: _save, child: const AppText('Guardar')),
      ],
    );
  }
}

/// Explica que a disciplina do registo é a do projeto. Devolve true se a
/// pessoa quiser mudar a disciplina do projeto.
Future<bool> showDisciplineInfoSheet(
  BuildContext context, {
  required String discipline,
  required String project,
  required bool canChange,
}) async {
  final change = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: AppColors.surface,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText('Disciplina',
                style: Theme.of(sheetContext).textTheme.titleLarge),
            const SizedBox(height: 10),
            AppText(
              tr('A disciplina do registo é a do projeto «{}»: {}. Todos os registos do projeto ficam com a mesma disciplina.',
                  [project, tr(discipline)]),
              style: const TextStyle(
                  fontSize: 15, height: 1.4, color: AppColors.textSecondary),
            ),
            if (canChange) ...[
              const SizedBox(height: 18),
              GradientButton(
                label: 'Mudar a disciplina do projeto',
                icon: Icons.edit_outlined,
                onPressed: () => Navigator.pop(sheetContext, true),
              ),
            ],
          ],
        ),
      ),
    ),
  );
  return change == true;
}
