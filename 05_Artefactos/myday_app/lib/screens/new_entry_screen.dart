import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../controllers/diary_controller.dart';
import '../controllers/settings_controller.dart';
import '../models/entry.dart';
import '../models/entry_visibility.dart';
import '../models/media_file.dart';
import '../models/photo_choice.dart';
import '../utils/app_colors.dart';
import '../utils/app_exception.dart';
import '../utils/app_routes.dart';
import '../utils/messages.dart';
import '../utils/validators.dart';
import '../widgets/app_background.dart';
import '../widgets/app_text_field.dart';
import '../widgets/audio_recorder_sheet.dart';
import '../widgets/gradient_button.dart';
import '../widgets/new_entry_widgets.dart';
import '../widgets/photo_picker.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/screen_title.dart';

class NewEntryScreen extends StatefulWidget {
  const NewEntryScreen({
    super.key,
    required this.diaryController,
    required this.settingsController,
    this.initialProject,
    this.entryToEdit,
  });

  final DiaryController diaryController;
  final SettingsController settingsController;

  /// Projeto já escolhido quando o registo é criado a partir do projeto.
  final String? initialProject;

  /// Registo a editar. Quando é null, o ecrã cria um registo novo.
  final Entry? entryToEdit;

  @override
  State<NewEntryScreen> createState() => _NewEntryScreenState();
}

class _NewEntryScreenState extends State<NewEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _textController = TextEditingController();
  final _tagsController = TextEditingController();

  late String _project = widget.entryToEdit?.project ?? widget.initialProject ?? _firstProject();
  late EntryVisibility _visibility = widget.entryToEdit?.visibility ?? EntryVisibility.private;
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;
  bool _isSaving = false;
  MediaFile? _media;
  PhotoChoice? _photo;
  ({double latitude, double longitude})? _location;
  bool _isLocating = false;

  bool get _isEditing => widget.entryToEdit != null;

  @override
  void initState() {
    super.initState();
    final entry = widget.entryToEdit;
    if (entry != null) {
      _titleController.text = entry.title;
      _textController.text = entry.text;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _textController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  String _firstProject() {
    final names = widget.diaryController.projectNames;
    return names.isEmpty ? '' : names.first;
  }

  /// A disciplina é a do projeto (prj_dis_id), como na base de dados.
  String get _disciplineLabel {
    final project = widget.diaryController.projectNamed(_project);
    if (project == null) return '—';
    return project.disciplineName ?? 'Sem disciplina';
  }

  Future<void> _selectAttachment(AttachmentType type) async {
    switch (type) {
      case AttachmentType.photo:
        await _choosePhoto();
      case AttachmentType.location:
        await _toggleLocation();
      case AttachmentType.video:
      case AttachmentType.audio:
        await _chooseMedia(type);
    }
  }

  /// Grava um vídeo (câmara ou galeria) ou um áudio. Cada registo tem um só.
  Future<void> _chooseMedia(AttachmentType type) async {
    if (_media?.type == type) {
      setState(() => _media = null);
      return;
    }
    if (!widget.settingsController.microphoneEnabled) {
      await showAlert(
        context,
        title: 'Microfone desligado',
        message: 'Ativa o microfone no Perfil, em Privacidade e permissões, para juntar áudio ou vídeo ao registo.',
      );
      return;
    }

    final media = type == AttachmentType.audio ? await showAudioRecorder(context) : await _pickVideo();
    if (media == null || !mounted) return;
    if (media.bytes.length > 20 * 1024 * 1024) {
      await showAlert(context, title: 'Ficheiro grande demais', message: 'O vídeo pode ter no máximo 20 MB.');
      return;
    }
    setState(() => _media = media);
  }

  Future<MediaFile?> _pickVideo() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.videocam_outlined),
              title: const Text('Gravar vídeo'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.video_library_outlined),
              title: const Text('Escolher da galeria'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return null;

    final file = await ImagePicker().pickVideo(source: source, maxDuration: const Duration(seconds: 30));
    if (file == null) return null;
    final extension = file.name.toLowerCase().endsWith('.mov') ? 'mov' : 'mp4';
    return MediaFile(type: AttachmentType.video, bytes: await file.readAsBytes(), extension: extension);
  }

  Future<void> _choosePhoto() async {
    final photo = await showEntryPhotoPicker(context, selected: _photo?.assetPath);
    if (photo != null) setState(() => _photo = photo);
  }

  Future<void> _toggleLocation() async {
    if (_location != null) {
      setState(() => _location = null);
      return;
    }
    if (!widget.settingsController.locationEnabled) {
      await showAlert(
        context,
        title: 'Localização desligada',
        message: 'Ativa a localização no Perfil, em Privacidade e permissões, para juntar o local ao registo.',
      );
      return;
    }

    setState(() => _isLocating = true);
    try {
      final location = await widget.diaryController.currentLocation();
      if (mounted) setState(() => _location = location);
    } on AppException catch (error) {
      if (mounted) await showErrorAlert(context, error);
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  String? get _locationLabel {
    final location = _location;
    if (location == null) return null;
    return '${location.latitude.toStringAsFixed(5)}, ${location.longitude.toStringAsFixed(5)}';
  }

  List<String> _parseTags() {
    return _tagsController.text
        .split(RegExp(r'[\s,]+'))
        .map((tag) => tag.replaceAll('#', '').trim())
        .where((tag) => tag.isNotEmpty)
        .toList();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      showInvalidFormAlert(context);
      return;
    }

    setState(() => _isSaving = true);
    try {
      final entryToEdit = widget.entryToEdit;
      if (entryToEdit != null) {
        await widget.diaryController.updateEntry(
          entryToEdit,
          title: _titleController.text,
          text: _textController.text,
          visibility: _visibility,
          location: entryToEdit.location,
          photo: _photo,
        );
        if (!mounted) return;
        showMessage(context, 'Registo atualizado.');
        Navigator.pop(context);
      } else {
        final entry = await widget.diaryController.addEntry(
          title: _titleController.text,
          text: _textController.text,
          project: _project,
          visibility: _visibility,
          tags: _parseTags(),
          location: _locationLabel,
          latitude: _location?.latitude,
          longitude: _location?.longitude,
          photo: _photo,
          media: _media,
        );
        if (!mounted) return;
        showMessage(context, 'Registo guardado.');
        Navigator.pushReplacementNamed(context, AppRoutes.entryDetail, arguments: entry);
      }
    } on AppException catch (error) {
      if (mounted) await showErrorAlert(context, error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              _TopBar(
                title: _isEditing ? 'Editar registo' : 'Novo registo',
                isSaving: _isSaving,
                onBack: () => Navigator.maybePop(context),
                onSave: _save,
              ),
              Expanded(
                child: Form(
                  key: _formKey,
                  autovalidateMode: _autovalidate,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                    children: [
                      AppTextField(
                        label: 'Título',
                        hint: 'Ex.: Derivadas: regra da cadeia',
                        controller: _titleController,
                        isRequired: true,
                        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white),
                        validator: (value) => Validators.requiredField(value, 'Dá um título ao registo'),
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'O que aprendeste hoje?',
                        hint: 'Escreve o que percebeste, as dúvidas ou o próximo passo.',
                        controller: _textController,
                        maxLines: 4,
                        isRequired: true,
                        validator: (value) => Validators.requiredField(value, 'Escreve o que aprendeste'),
                      ),
                      // Ao editar, só se troca a fotografia (o projeto, as tags
                      // e o local ficam como estavam).
                      const SizedBox(height: 16),
                      if (_isEditing)
                        OutlinedButton.icon(
                          onPressed: _choosePhoto,
                          icon: const Icon(Icons.photo_outlined),
                          label: const Text('Trocar fotografia'),
                        )
                      else
                        AttachmentButtons(
                          selected: {
                            if (_photo != null) AttachmentType.photo,
                            if (_media != null) _media!.type,
                            if (_location != null) AttachmentType.location,
                          },
                          loading: _isLocating ? AttachmentType.location : null,
                          onTap: _selectAttachment,
                        ),
                      if (_media != null) ...[
                        const SizedBox(height: 12),
                        MediaPreview(media: _media!, onRemove: () => setState(() => _media = null)),
                      ],
                      if (_photo != null) ...[
                        const SizedBox(height: 12),
                        PhotoPreview(
                          image: _photo!.bytes != null
                              ? MemoryImage(_photo!.bytes!)
                              : AssetImage(_photo!.assetPath!),
                          onRemove: () => setState(() => _photo = null),
                        ),
                      ],
                      const SizedBox(height: 16),
                      EntryOptionsCard(
                        location: _isEditing
                            ? widget.entryToEdit!.location ?? 'Sem local'
                            : _isLocating
                                ? 'A obter posição…'
                                : _locationLabel ?? 'Sem local',
                        discipline: _disciplineLabel,
                        project: _project.isEmpty ? 'Sem projetos' : _project,
                        projects: widget.diaryController.projectNames,
                        onProjectChanged: _isEditing ? null : (project) => setState(() => _project = project),
                      ),
                      if (!_isEditing) ...[
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Tags',
                          hint: '#derivadas #cálculo',
                          icon: Icons.tag_rounded,
                          controller: _tagsController,
                        ),
                      ],
                      const SizedBox(height: 18),
                      VisibilitySelector(
                        selected: _visibility,
                        onChanged: (visibility) => setState(() => _visibility = visibility),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.isSaving, required this.onBack, required this.onSave});

  final String title;
  final bool isSaving;
  final VoidCallback onBack;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 20, 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.surfaceBorder)),
      ),
      child: Row(
        children: [
          RoundIconButton(icon: Icons.chevron_left_rounded, tooltip: 'Voltar', onPressed: onBack),
          Expanded(
            child: Center(
              child: ScreenTitle(
                title,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
              ),
            ),
          ),
          GradientButton(label: 'Guardar', height: 40, expand: false, isLoading: isSaving, onPressed: onSave),
        ],
      ),
    );
  }
}
