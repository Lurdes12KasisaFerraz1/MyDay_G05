import 'package:flutter/material.dart';

import '../controllers/project_controller.dart';
import '../models/discipline.dart';
import '../models/entry_visibility.dart';
import '../models/photo_choice.dart';
import '../models/project.dart';
import '../models/subject.dart';
import '../utils/app_colors.dart';
import '../utils/app_exception.dart';
import '../utils/app_images.dart';
import '../utils/app_routes.dart';
import '../utils/messages.dart';
import '../utils/validators.dart';
import '../widgets/app_background.dart';
import '../widgets/app_text.dart';
import '../widgets/app_text_field.dart';
import '../widgets/gradient_button.dart';
import '../widgets/photo_picker.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/screen_title.dart';

/// Novo projeto. Com [projectToEdit] o mesmo ecrã serve para editar um
/// projeto que já existe (nome, descrição, disciplina, visibilidade e capa).
class NewProjectScreen extends StatefulWidget {
  const NewProjectScreen(
      {super.key, required this.projectController, this.projectToEdit});

  final ProjectController projectController;
  final Project? projectToEdit;

  @override
  State<NewProjectScreen> createState() => _NewProjectScreenState();
}

class _NewProjectScreenState extends State<NewProjectScreen> {
  /// Tamanho de prj_nome na base de dados.
  static const int _nameMaxLength = 40;

  final _formKey = GlobalKey<FormState>();
  late final _nameController =
      TextEditingController(text: widget.projectToEdit?.name);
  late final _descriptionController =
      TextEditingController(text: widget.projectToEdit?.description);
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;

  /// Disciplina do projeto (prj_dis_id). Pode ficar sem disciplina.
  late Discipline? _discipline = _initialDiscipline();
  late EntryVisibility _visibility =
      widget.projectToEdit?.visibility ?? EntryVisibility.private;

  bool get _isEditing => widget.projectToEdit != null;

  /// Ao editar, a disciplina atual do projeto; num projeto novo, a primeira.
  Discipline? _initialDiscipline() {
    final disciplines = widget.projectController.disciplines;
    final project = widget.projectToEdit;
    if (project == null) return disciplines.isEmpty ? null : disciplines.first;
    for (final discipline in disciplines) {
      if (discipline.id == project.disciplineId ||
          discipline.name == project.disciplineName) {
        return discipline;
      }
    }
    return null;
  }

  bool _isSaving = false;

  /// Capa escolhida: uma imagem da app ou uma foto do telemóvel. Sem escolha,
  /// sugere-se a imagem da disciplina ou, se já estiver noutro projeto meu,
  /// outra que ainda não use.
  PhotoChoice? _coverChoice;

  ImageProvider get _coverPreview {
    final bytes = _coverChoice?.bytes;
    if (bytes != null) return MemoryImage(bytes);
    final editing = widget.projectToEdit;
    if (editing != null && _coverChoice == null) {
      return AppImages.provider(editing.coverImage);
    }
    final suggested = AppImages.coverNotIn(
        Subject.fromDiscipline(_discipline?.name),
        widget.projectController.usedCovers);
    return AssetImage(_coverChoice?.assetPath ?? suggested);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _chooseCover() async {
    final choice =
        await showCoverPicker(context, selected: _coverChoice?.assetPath);
    if (choice != null) setState(() => _coverChoice = choice);
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      showInvalidFormAlert(context);
      return;
    }

    if (_isEditing) return _saveChanges();

    setState(() => _isSaving = true);
    try {
      var project = await widget.projectController.createProject(
        name: _nameController.text,
        description: _descriptionController.text,
        visibility: _visibility,
        discipline: _discipline,
        coverImage: _coverChoice?.assetPath,
      );
      // Uma foto do telemóvel só se envia depois de o projeto existir.
      final cover = _coverChoice;
      if (cover != null && cover.bytes != null) {
        project = await widget.projectController.changeCover(project, cover);
      }
      if (!mounted) return;
      showMessage(context, 'Projeto criado. Já podes adicionar registos.');
      Navigator.pushReplacementNamed(context, AppRoutes.projectDetail,
          arguments: project);
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      await showErrorAlert(context, error);
    }
  }

  /// Guarda as alterações de um projeto que já existe e volta ao detalhe.
  Future<void> _saveChanges() async {
    setState(() => _isSaving = true);
    try {
      var project = await widget.projectController.updateProject(
        widget.projectToEdit!,
        name: _nameController.text,
        description: _descriptionController.text,
        visibility: _visibility,
        discipline: _discipline,
      );
      final cover = _coverChoice;
      if (cover != null) {
        project = await widget.projectController.changeCover(project, cover);
      }
      if (!mounted) return;
      showMessage(context, 'Projeto atualizado.');
      Navigator.pop(context, project);
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      await showErrorAlert(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Form(
            key: _formKey,
            autovalidateMode: _autovalidate,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Row(
                  children: [
                    RoundIconButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: 'Voltar',
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                        child: ScreenTitle(
                            _isEditing ? 'Editar projeto' : 'Novo projeto')),
                  ],
                ),
                const SizedBox(height: 20),
                _CoverPreview(image: _coverPreview, onTap: _chooseCover),
                const SizedBox(height: 18),
                AppTextField(
                  label: 'Nome',
                  hint: 'Ex.: Física I',
                  icon: Icons.folder_outlined,
                  controller: _nameController,
                  maxLength: _nameMaxLength,
                  isRequired: true,
                  validator: (value) =>
                      Validators.requiredField(value, 'Dá um nome ao projeto'),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Descrição',
                  hint: 'Sobre o que vais registar neste projeto?',
                  controller: _descriptionController,
                  maxLines: 3,
                ),
                const SizedBox(height: 18),
                AppText('Disciplina',
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final Discipline? discipline in [
                      ...widget.projectController.disciplines,
                      null
                    ])
                      ChoiceChip(
                        label: AppText(discipline?.name ?? 'Sem disciplina'),
                        selected: discipline?.id == _discipline?.id,
                        showCheckmark: false,
                        onSelected: (_) =>
                            setState(() => _discipline = discipline),
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.glass,
                        side: const BorderSide(color: AppColors.glassBorder),
                        labelStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                AppText('Quem pode ver',
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                SegmentedButton<EntryVisibility>(
                  segments: [
                    for (final visibility in EntryVisibility.values)
                      ButtonSegment(
                          value: visibility, label: AppText(visibility.label)),
                  ],
                  selected: {_visibility},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) =>
                      setState(() => _visibility = selection.first),
                  style: SegmentedButton.styleFrom(
                    backgroundColor: AppColors.glass,
                    foregroundColor: AppColors.textSecondary,
                    selectedBackgroundColor: const Color(0x29FFFFFF),
                    selectedForegroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.glassBorder),
                  ),
                ),
                const SizedBox(height: 26),
                GradientButton(
                  label: _isEditing ? 'Guardar alterações' : 'Criar projeto',
                  showArrow: !_isEditing,
                  isLoading: _isSaving,
                  onPressed: _create,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CoverPreview extends StatelessWidget {
  const _CoverPreview({required this.image, required this.onTap});

  final ImageProvider image;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Image(
              image: image,
              height: 160,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: AppImages.fallback,
            ),
            Positioned(
              right: 12,
              bottom: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                    color: const Color(0xCC0B0B0E),
                    borderRadius: BorderRadius.circular(999)),
                child: const Row(
                  children: [
                    Icon(Icons.photo_library_outlined,
                        size: 16, color: Colors.white),
                    SizedBox(width: 6),
                    AppText(
                      'Mudar capa',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
